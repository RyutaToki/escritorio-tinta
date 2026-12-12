/* crono-igt: lee el tiempo de partida (IGT) de ELDEN RING, igual que SoulSplitter
 * (el autosplitter de LiveSplit que usan los speedrunners).
 *
 *  - IGT        = [[FD4Time] + 0xA0]                 (int32, milisegundos)
 *  - Pantalla   = [[MenuManImp] + 0x730]  0 = en juego, 1 = cargando, 256 = menú
 *  - Negro      = [[MenuManImp] + 0x18] bits 0 y 16 a 1, bit 8 a 0
 *  - HUD        = [[[FD4Time] + 0x58] + 0x9] bit 0
 * Solo lee: no escribe nada en el juego (escribir cerraba el juego con el
 * Randomizer/ModEngine). Una lectura de 0 (salir al menú) no borra el tiempo.
 *
 * Solo toca procesos "eldenring.exe" del mismo usuario. Necesita cap_sys_ptrace.
 *
 * Órdenes por stdin:  run | stop | zero
 * Salida (cada ~16 ms): igt <ms> | menu | nojuego | nopatron | sinpermiso
 */
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/uio.h>
#include <unistd.h>

static pid_t pid;
static int sin_permiso;

static pid_t buscar_pid(void) {
    DIR *d = opendir("/proc");
    struct dirent *e;
    pid_t r = 0;
    uid_t yo = getuid();
    while (d && (e = readdir(d))) {
        char ruta[64], comm[64] = {0};
        pid_t p = atoi(e->d_name);
        if (p <= 0) continue;
        snprintf(ruta, sizeof ruta, "/proc/%d/comm", p);
        FILE *f = fopen(ruta, "r");
        if (!f) continue;
        if (fgets(comm, sizeof comm, f)) comm[strcspn(comm, "\n")] = 0;
        fclose(f);
        if (strcmp(comm, "eldenring.exe")) continue;
        struct stat st;
        snprintf(ruta, sizeof ruta, "/proc/%d", p);
        if (stat(ruta, &st) || st.st_uid != yo) continue;
        r = p;
        break;
    }
    if (d) closedir(d);
    return r;
}

static int leer(uint64_t addr, void *buf, size_t n) {
    struct iovec l = {buf, n}, r = {(void *)addr, n};
    ssize_t k = process_vm_readv(pid, &l, 1, &r, 1, 0);
    if (k < 0 && errno == EPERM) sin_permiso = 1;
    return k == (ssize_t)n;
}

static int escribir(uint64_t addr, const void *buf, size_t n) {
    struct iovec l = {(void *)buf, n}, r = {(void *)addr, n};
    return process_vm_writev(pid, &l, 1, &r, 1, 0) == (ssize_t)n;
}

static uint64_t ptr(uint64_t a) {
    uint64_t v = 0;
    return a && leer(a, &v, 8) ? v : 0;
}

/* Busca los patrones en el ejecutable y resuelve las direcciones relativas a RIP. */
#define NPAT 2
static const char *patrones[NPAT] = {
    /* FD4Time */
    "48 8b 05 ? ? ? ? 4c 8b 40 08 4d 85 c0 74 0d 45 0f b6 80 be 00 00 00 e9 13 00 00 00",
    /* MenuManImp */
    "48 8b 0d ? ? ? ? 48 8b 53 08 48 8b 92 d8 00 00 00 48 83 c4 20 5b",
};
static uint64_t dir[NPAT];

static int compilar(const char *s, int *out) {
    int n = 0;
    while (*s) {
        while (*s == ' ') s++;
        if (!*s) break;
        if (*s == '?') { out[n++] = -1; s++; }
        else { out[n++] = (int)strtol(s, (char **)&s, 16); }
    }
    return n;
}

static int buscar_patrones(void) {
    int pat[NPAT][64], np[NPAT];
    for (int k = 0; k < NPAT; k++) { np[k] = compilar(patrones[k], pat[k]); dir[k] = 0; }
    char ruta[64], linea[1024];
    snprintf(ruta, sizeof ruta, "/proc/%d/maps", pid);
    FILE *f = fopen(ruta, "r");
    if (!f) return 0;
    /* Proton/Wine puede copiar las secciones del ejecutable a memoria anónima, así
     * que /proc/maps solo nombra la cabecera: se busca la base (cabecera, offset 0)
     * y se recorre toda la imagen según SizeOfImage del PE. */
    uint64_t base = 0, fin = 0;
    while (fgets(linea, sizeof linea, f)) {
        uint64_t a, b, off;
        if (sscanf(linea, "%lx-%lx %*s %lx", &a, &b, &off) != 3) continue;
        if (off == 0 && strstr(linea, "eldenring.exe")) { base = a; break; }
    }
    if (base) {
        uint32_t lfanew = 0, tam = 0;
        if (leer(base + 0x3c, &lfanew, 4) && leer(base + lfanew + 24 + 56, &tam, 4))
            fin = base + tam;
    }
    rewind(f);
    unsigned char *buf = NULL;
    size_t cap = 0;
    while (fgets(linea, sizeof linea, f)) {
        uint64_t a, b;
        char perm[8];
        if (sscanf(linea, "%lx-%lx %7s", &a, &b, perm) != 3) continue;
        if (perm[0] != 'r') continue;
        if (fin) {
            if (b <= base || a >= fin) continue;
            if (a < base) a = base;
            if (b > fin) b = fin;
        } else if (!strstr(linea, "eldenring.exe")) continue;
        size_t n = b - a;
        if (n > cap) { free(buf); buf = malloc(n); cap = n; }
        if (!buf || !leer(a, buf, n)) continue;
        for (int k = 0; k < NPAT; k++) {
            for (size_t i = 0; !dir[k] && i + np[k] <= n; i++) {
                int j = 0;
                while (j < np[k] && (pat[k][j] < 0 || buf[i + j] == pat[k][j])) j++;
                if (j == np[k]) {
                    int32_t rel;
                    memcpy(&rel, buf + i + 3, 4);
                    dir[k] = a + i + 7 + (int64_t)rel;
                }
            }
        }
    }
    free(buf);
    fclose(f);
    return dir[0] != 0;
}

static int pantalla_negra(void) {
    uint64_t m = ptr(dir[1]);
    int32_t estado = -1, flag = 0;
    if (!m || !leer(m + 0x730, &estado, 4) || estado != 0) return 0;
    if (!leer(m + 0x18, &flag, 4)) return 0;
    return (flag & 1) == 1 && ((flag >> 8) & 1) == 0 && ((flag >> 16) & 1) == 1;
}

static void activar_hud(void) {
    uint64_t t = ptr(dir[0]);
    uint64_t h = t ? ptr(t + 0x58) : 0;
    unsigned char b;
    if (h && leer(h + 0x9, &b, 1)) { b |= 1; escribir(h + 0x9, &b, 1); }
}

int main(void) {
    setvbuf(stdout, NULL, _IOLBF, 0);
    fcntl(0, F_SETFL, fcntl(0, F_GETFL) | O_NONBLOCK);
    int corriendo = 0, listo = 0;
    int32_t guardado = 0;
    char ent[256];
    size_t nent = 0;
    for (;;) {
        /* órdenes */
        ssize_t r = read(0, ent + nent, sizeof ent - 1 - nent);
        if (r == 0) return 0; /* el cronómetro se cerró */
        if (r > 0) nent += r;
        char *nl;
        while ((nl = memchr(ent, '\n', nent))) {
            *nl = 0;
            int32_t cero = 0;
            uint64_t t = pid && listo ? ptr(dir[0]) : 0;
            if (!strcmp(ent, "run")) { corriendo = 1; guardado = 0; (void)t; }
            else if (!strcmp(ent, "stop")) { corriendo = 0; guardado = 0; }
            (void)cero; /* "zero" ya no escribe en el juego */
            nent -= (nl - ent) + 1;
            memmove(ent, nl + 1, nent);
        }
        if (nent >= sizeof ent - 1) nent = 0;

        if (pid && kill(pid, 0) != 0) pid = 0;
        if (!pid) {
            listo = 0;
            pid = buscar_pid();
            if (!pid) { puts(corriendo ? "nojuego-corre" : "nojuego"); sleep(1); continue; }
            sleep(2); /* deja que el juego termine de cargar el ejecutable */
        }
        if (!listo) {
            sin_permiso = 0;
            listo = buscar_patrones();
            if (!listo) {
                puts(sin_permiso ? "sinpermiso" : "nopatron");
                sleep(2);
                continue;
            }
        }
        uint64_t t = ptr(dir[0]);
        int32_t igt = 0;
        if (!t || !leer(t + 0xa0, &igt, 4)) { puts("menu"); usleep(16000); continue; }
        if (corriendo) {
            /* solo lectura: escribir en la memoria del juego lo cerraba con el Randomizer */
            if (igt != 0)
                guardado = igt;
            printf("igt %d\n", guardado);
        } else {
            printf("igt %d\n", igt);
        }
        usleep(16000);
    }
}
