//!HOOK OUTPUT
//!BIND HOOKED
//!SAVE NEBULA
//!WIDTH HOOKED.w 4 /
//!HEIGHT HOOKED.h 4 /
//!DESC Nebuleuse (quart de resolution : elle est floue, 16x moins couteux)

// ORIGIN, SIZE (cet ecran) et TOTAL (tous les ecrans) : ajoutes par space-wallpaper

// La source code l'heure reelle dans sa couleur (voir space-wallpaper) : tous les
// ecrans restent synchrones, meme apres avoir ete masques
float heure() {
    vec3 a = floor(HOOKED_tex(vec2(0.001)).rgb * 15.0 + 0.5);
    vec3 b = floor(HOOKED_tex(vec2(0.999, 0.001)).rgb * 15.0 + 0.5);
    return (dot(a, vec3(1048576.0, 65536.0, 4096.0)) + dot(b, vec3(256.0, 16.0, 1.0))) / 1000.0;
}

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * noise(p);
        p = mat2(1.6, 1.2, -1.2, 1.6) * p;
        a *= 0.5;
    }
    return v;
}

vec4 hook() {
    float t = heure();
    vec2 px = ORIGIN + HOOKED_pos * SIZE;
    vec2 q = px / 900.0;

    vec2 warp = vec2(fbm(q + vec2(0.0, t * 0.006)), fbm(q + vec2(5.2, 1.3) - vec2(t * 0.005, 0.0)));
    float cloud = fbm(q + 1.8 * warp + vec2(t * 0.004, 0.0));
    float hue = fbm(q * 0.6 + 9.0);

    vec3 col = vec3(0.008, 0.010, 0.024);
    vec3 neb = mix(vec3(0.05, 0.16, 0.34), vec3(0.34, 0.07, 0.34), smoothstep(0.35, 0.65, hue));
    col += neb * pow(smoothstep(0.32, 0.85, cloud), 2.0) * 1.1;
    col += vec3(0.05, 0.22, 0.24) * pow(smoothstep(0.5, 0.9, warp.x), 3.0);

    return vec4(col, 1.0);
}

//!HOOK OUTPUT
//!BIND HOOKED
//!BIND NEBULA
//!DESC Etoiles, planete, etoiles filantes

// La source code l'heure reelle dans sa couleur (voir space-wallpaper) : tous les
// ecrans restent synchrones, meme apres avoir ete masques
float heure() {
    vec3 a = floor(HOOKED_tex(vec2(0.001)).rgb * 15.0 + 0.5);
    vec3 b = floor(HOOKED_tex(vec2(0.999, 0.001)).rgb * 15.0 + 0.5);
    return (dot(a, vec3(1048576.0, 65536.0, 4096.0)) + dot(b, vec3(256.0, 16.0, 1.0))) / 1000.0;
}

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * noise(p);
        p = mat2(1.6, 1.2, -1.2, 1.6) * p;
        a *= 0.5;
    }
    return v;
}

// Une couche d'etoiles : au plus une par case de `cell` pixels
vec3 stars(vec2 px, float cell, float density, float radius, float speed, float t) {
    px.x += t * speed;
    vec2 id = floor(px / cell);
    float h = hash(id);
    if (h > density) return vec3(0);
    vec2 center = (id + 0.15 + 0.7 * vec2(hash(id + 17.0), hash(id + 41.0))) * cell;
    float d = length(px - center);
    float twinkle = 0.75 + 0.25 * sin(t * (0.6 + 2.5 * hash(id + 5.0)) + 6.28 * hash(id + 9.0));
    vec3 tint = mix(vec3(0.65, 0.75, 1.0), vec3(1.0, 0.85, 0.65), hash(id + 3.0));
    float glow = exp(-d * d / (radius * radius)) + 0.12 * exp(-d / (radius * 2.5));
    return tint * glow * twinkle * (0.45 + 0.55 * hash(id + 23.0));
}

// Une etoile filante toutes les `period` secondes
vec3 meteor(vec2 px, float period, float seed, float t) {
    float n = floor((t + seed) / period);
    float age = t + seed - n * period;
    if (age > 1.4) return vec3(0);
    vec2 r = vec2(hash(vec2(n, seed)), hash(vec2(seed, n + 7.0)));
    vec2 dir = normalize(vec2(r.x < 0.5 ? 1.0 : -1.0, 0.35 + 0.3 * r.y));
    vec2 head = r * TOTAL * vec2(1.0, 0.5) + dir * age * 900.0;
    vec2 rel = px - head;
    float back = clamp(-dot(rel, dir), 0.0, 220.0);
    float d = length(rel + dir * back);
    float fade = sin(3.14159 * age / 1.4);
    return vec3(0.8, 0.9, 1.0) * exp(-d * d / 2.5) * (1.0 - back / 220.0) * fade;
}

// Planete a anneaux, en bas a droite de l'ensemble
vec3 planet(vec3 bg, vec2 px, float t) {
    float R = TOTAL.y * 0.12;
    vec2 p = (px - vec2(TOTAL.x - TOTAL.y * 0.42, TOTAL.y * 0.70)) / R;
    float c = cos(0.35), s = sin(0.35);
    p = mat2(c, -s, s, c) * p;
    float d = length(p);
    float aa = 1.5 / R;

    bg += vec3(0.20, 0.35, 0.65) * exp(-max(d - 1.0, 0.0) * 9.0) * 0.45;
    vec3 col = bg;
    float body = smoothstep(1.0 + aa, 1.0 - aa, d);
    if (body > 0.0) {
        vec3 n = vec3(p, sqrt(max(1.0 - d * d, 0.0)));
        float lon = atan(n.x, n.z) + t * 0.03;
        float band = fbm(vec2(lon * 1.5, n.y * 7.0 + 0.6 * fbm(vec2(lon * 3.0, n.y * 4.0))));
        vec3 surf = mix(vec3(0.16, 0.12, 0.28), vec3(0.78, 0.55, 0.42), smoothstep(0.25, 0.72, band));
        float light = max(dot(n, normalize(vec3(-0.7, -0.45, 0.55))), 0.0);
        col = mix(bg, surf * (0.04 + light) + vec3(0.15, 0.3, 0.6) * pow(1.0 - n.z, 3.0), body);
    }
    float r = length(p * vec2(1.0, 3.6));
    float ring = smoothstep(1.35, 1.42, r) * smoothstep(2.25, 2.15, r);
    ring *= 0.35 + 0.65 * noise(vec2(r * 22.0, 0.5));
    ring *= 1.0 - 0.85 * smoothstep(1.72, 1.76, r) * smoothstep(1.86, 1.82, r);
    if (p.y < 0.0 && d < 1.0) ring *= 1.0 - body;  // arriere de l'anneau cache
    return mix(col, vec3(0.72, 0.62, 0.55), ring * 0.75);
}

vec4 hook() {
    float t = heure();
    vec2 px = ORIGIN + HOOKED_pos * SIZE;
    vec3 col = NEBULA_tex(HOOKED_pos).rgb;

    col += stars(px, 23.0, 0.20, 0.8, 1.0, t) * 0.55;
    col += stars(px + 311.0, 67.0, 0.22, 1.3, 2.5, t) * 0.85;
    col += stars(px + 977.0, 211.0, 0.25, 2.2, 5.0, t);

    col = planet(col, px, t);
    col += meteor(px, 11.0, 2.0, t) + meteor(px, 29.0, 13.0, t);

    col += (hash(px + fract(t)) - 0.5) / 255.0;  // evite les bandes dans les degrades
    return vec4(col, 1.0);
}
