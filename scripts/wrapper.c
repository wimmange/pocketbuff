/*
 * Pocketbuff launcher — replaces the npm shim at $PREFIX/bin/freebuff.
 *
 * Three jobs, all of them things a shell shim cannot do reliably on Android:
 *
 *   1. Scrub LD_* from the environment. A parent shell's LD_LIBRARY_PATH
 *      poisons glibc's loader and produces unrelated "cannot open shared
 *      object" errors.
 *   2. Give libuv a readable /proc/stat. Android 11+ denies it to apps, so
 *      uv_cpu_info() fails and the CLI dies with "Failed to get CPU
 *      information". We hand it a static file through proot.
 *   3. Detect that upstream's updater replaced the runner and re-patch it
 *      before exec. This is the piece the old approach was missing.
 *
 * Compiled for Bionic (Termux's libc), never for glibc: it has to start
 * before any glibc loader rewriting exists.
 *
 * Build: cc -O2 -static -o freebuff-launcher wrapper.c   (see Makefile)
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <libgen.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

#define MAX_PATH_LEN 4096
#define MAX_ARGS 512

static void die_msg(const char *msg, const char *detail) {
    fprintf(stderr, "\033[1mpocketbuff\033[0m %s\n", msg);
    if (detail && detail[0]) fprintf(stderr, "  %s\n", detail);
    exit(127);
}

/* "size:mtime" for a file, or -1. */
static int signature(const char *path, char *out, size_t n) {
    struct stat st;
    if (stat(path, &st) != 0) return -1;
    snprintf(out, n, "%lld:%lld", (long long)st.st_size, (long long)st.st_mtime);
    return 0;
}

static int read_first_line(const char *path, char *out, size_t n) {
    FILE *f = fopen(path, "r");
    if (!f) return -1;
    if (!fgets(out, (int)n, f)) { fclose(f); return -1; }
    fclose(f);
    size_t len = strlen(out);
    while (len > 0 && (out[len - 1] == '\n' || out[len - 1] == '\r')) out[--len] = '\0';
    return 0;
}

/* Join two path parts, and treat truncation as a real error rather than
 * silently handing the loader half a path. */
static void join_path(char *out, size_t n, const char *a, const char *b) {
    const int r = snprintf(out, n, "%s/%s", a, b);
    if (r < 0 || (size_t)r >= n) die_msg("path too long to handle", a);
}

static int exists(const char *path) {
    struct stat st;
    return stat(path, &st) == 0;
}

/* Write a /proc/stat that satisfies libuv: one aggregate cpu line plus one
 * per CPU. Values are zero because nothing in the CLI depends on the counts. */
static int write_fake_stat(const char *path, int ncpu) {
    FILE *f = fopen(path, "w");
    int i;
    if (!f) return -1;
    fputs("cpu  0 0 0 0 0 0 0 0 0 0\n", f);
    for (i = 0; i < ncpu; i++) fprintf(f, "cpu%d 0 0 0 0 0 0 0 0 0 0\n", i);
    fputs("intr 0\nctxt 0\nbtime 1700000000\nprocesses 1\nprocs_running 1\nprocs_blocked 0\n", f);
    fclose(f);
    return 0;
}

static int cpu_count(void) {
    long n = sysconf(_SC_NPROCESSORS_ONLN);
    if (n < 1) n = 4;
    if (n > 64) n = 64;
    return (int)n;
}

int main(int argc, char **argv) {
    char home[MAX_PATH_LEN], cfg[MAX_PATH_LEN], bin[MAX_PATH_LEN];
    char stamp_path[MAX_PATH_LEN], sig[128], want[128];
    const char *prefix = getenv("PREFIX");
    const char *xdg = getenv("XDG_CONFIG_HOME");
    const char *repair_cmd = getenv("POCKETBUFF_REPAIR");

    /* 1. Scrub loader variables before anything else. */
    unsetenv("LD_LIBRARY_PATH");
    unsetenv("LD_PRELOAD");
    unsetenv("LD_DEBUG");
    unsetenv("LD_ASSUME_KERNEL");

    if (!prefix || !prefix[0]) prefix = "/data/data/com.termux/files/usr";
    if (!xdg || !xdg[0]) {
        const char *h = getenv("HOME");
        if (!h || !h[0]) die_msg("HOME is not set", "Start Termux and try again.");
        const int r = snprintf(home, sizeof home, "%s", h);
        if (r < 0 || (size_t)r >= sizeof home) die_msg("HOME is too long to handle", h);
        join_path(cfg, sizeof cfg, home, ".config/manicode");
    } else {
        join_path(cfg, sizeof cfg, xdg, "manicode");
    }

    join_path(bin, sizeof bin, cfg, "freebuff");
    join_path(stamp_path, sizeof stamp_path, cfg, ".pocketbuff-stamp");

    if (!exists(bin)) {
        char hint[512];
        snprintf(hint, sizeof hint,
                 "node %s/lib/node_modules/freebuff/index.js --version", prefix);
        die_msg("the Freebuff runner is not installed yet.", hint);
    }

    /* 3. Re-patch when the binary changed (upstream auto-update). */
    if (signature(bin, sig, sizeof sig) == 0) {
        if (read_first_line(stamp_path, want, sizeof want) != 0 || strcmp(sig, want) != 0) {
            char cmd[1024];
            int rc;
            if (repair_cmd && repair_cmd[0]) {
                snprintf(cmd, sizeof cmd, "%s", repair_cmd);
            } else {
                snprintf(cmd, sizeof cmd, "%s/bin/pocketbuff repair --quiet", prefix);
            }
            rc = system(cmd);
            if (rc != 0) {
                fprintf(stderr, "\033[1mpocketbuff\033[0m repair after update failed.\n"
                                "  Run: pocketbuff doctor\n");
            }
        }
    }

    /* 2. Fake /proc/stat via proot when available. */
    {
        const char *tmp = getenv("TMPDIR");
        char fake[MAX_PATH_LEN], proot[MAX_PATH_LEN];
        if (!tmp || !tmp[0]) tmp = "/tmp";
        join_path(fake, sizeof fake, tmp, ".pocketbuff-stat");
        join_path(proot, sizeof proot, prefix, "bin/proot");

        if (!exists(proot) || getenv("POCKETBUFF_NO_PROOT")) {
            execv(bin, argv);
            die_msg("could not start the runner", strerror(errno));
        }

        if (write_fake_stat(fake, cpu_count()) != 0) {
            execv(bin, argv);
            die_msg("could not start the runner", strerror(errno));
        }

        {
            char bindarg[MAX_PATH_LEN + 32];
            char *args[MAX_ARGS];
            int i, k = 0;
            snprintf(bindarg, sizeof bindarg, "-b%s:/proc/stat", fake);
            args[k++] = (char *)"proot";
            args[k++] = bindarg;
            args[k++] = bin;
            for (i = 1; i < argc && k < MAX_ARGS - 1; i++) args[k++] = argv[i];
            args[k] = NULL;
            execv(proot, args);
            /* proot missing at exec time: fall through to a direct start. */
            execv(bin, argv);
            die_msg("could not start the runner", strerror(errno));
        }
    }
    return 127;
}
