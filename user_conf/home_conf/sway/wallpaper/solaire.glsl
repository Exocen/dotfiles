//!HOOK OUTPUT
//!BIND HOOKED
//!SAVE NEBULA
//!WIDTH HOOKED.w 4 /
//!HEIGHT HOOKED.h 4 /
//!DESC Nebuleuse multicolore (quart de resolution : elle est floue, 16x moins couteux)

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
    vec2 q = px / 800.0;

    vec2 warp = vec2(fbm(q + vec2(0.0, t * 0.006)), fbm(q + vec2(5.2, 1.3) - vec2(t * 0.005, 0.0)));
    float cloud = fbm(q + 1.8 * warp + vec2(t * 0.004, 0.0));
    float hue = fbm(q * 0.55 + 9.0);
    float hue2 = fbm(q * 0.7 + 31.0 + warp);

    vec3 neb = mix(vec3(0.02, 0.30, 0.34), vec3(0.42, 0.05, 0.38), smoothstep(0.38, 0.56, hue));
    neb = mix(neb, vec3(0.50, 0.20, 0.03), smoothstep(0.52, 0.68, hue2));
    neb = mix(neb, vec3(0.06, 0.12, 0.48), smoothstep(0.50, 0.34, hue2));
    vec3 col = vec3(0.008, 0.008, 0.022);
    col += neb * pow(smoothstep(0.32, 0.85, cloud), 2.0) * 0.95;
    col += vec3(0.04, 0.22, 0.10) * pow(smoothstep(0.52, 0.9, warp.y), 3.0);
    return vec4(col, 1.0);
}

//!HOOK OUTPUT
//!BIND HOOKED
//!BIND NEBULA
//!DESC Systeme solaire, etoiles, etoiles filantes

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

// Geometrie : Soleil entier sur un ecran, orbites etalees sur l'ensemble
vec2 sunPos() {
    float dx = TOTAL.x > 2.5 * TOTAL.y ? -0.3 * TOTAL.y : 0.0;
    return vec2(TOTAL.x * 0.5 + dx, TOTAL.y * 0.5);
}

vec2 orbit(float k) {
    float a = 0.47 * TOTAL.x;
    return vec2(a * k, 0.45 * TOTAL.y * k);
}

// k : rayon d'orbite, radius (pour 1440 px de haut), periode (s), phase
vec4 planetData(int i) {
    if (i == 0) return vec4(0.15, 13.0, 40.0, 0.6);    // Mercure
    if (i == 1) return vec4(0.22, 22.0, 65.0, 3.9);    // Venus
    if (i == 2) return vec4(0.31, 25.0, 95.0, 2.2);    // Terre
    if (i == 3) return vec4(0.39, 18.0, 140.0, 5.4);   // Mars
    if (i == 4) return vec4(0.56, 66.0, 320.0, 0.9);   // Jupiter
    if (i == 5) return vec4(0.71, 50.0, 480.0, 2.7);   // Saturne
    if (i == 6) return vec4(0.85, 36.0, 720.0, 0.2);   // Uranus
    return vec4(0.98, 34.0, 960.0, 3.5);               // Neptune
}

// Couleur de la surface : n = normale de la sphere, lon = longitude qui tourne
vec3 surface(int i, vec3 n, float lon) {
    vec2 m = vec2(lon * 2.0, n.y * 3.0);
    if (i == 0) return mix(vec3(0.28, 0.26, 0.25), vec3(0.68, 0.64, 0.60), fbm(m * 2.5));
    if (i == 1) return mix(vec3(0.80, 0.50, 0.18), vec3(1.0, 0.90, 0.62), fbm(m + 2.0 * fbm(m)));
    if (i == 2) {
        vec3 c = mix(vec3(0.03, 0.18, 0.60), vec3(0.12, 0.55, 0.18), smoothstep(0.50, 0.56, fbm(m * 1.3 + 4.0)));
        c = mix(c, vec3(0.95), smoothstep(0.55, 0.75, fbm(m * vec2(1.5, 2.5) + 11.0)));
        return mix(c, vec3(0.95), smoothstep(0.78, 0.90, abs(n.y)));
    }
    if (i == 3) {
        vec3 c = mix(vec3(0.45, 0.10, 0.04), vec3(0.95, 0.42, 0.16), fbm(m * 2.0));
        return mix(c, vec3(0.95, 0.90, 0.88), smoothstep(0.85, 0.93, abs(n.y)));
    }
    if (i == 4) {
        float band = sin(n.y * 17.0 + 2.5 * fbm(m * vec2(1.0, 2.0))) * 0.5 + 0.5;
        vec3 c = mix(vec3(0.62, 0.32, 0.18), vec3(0.96, 0.85, 0.66), band);
        float spot = length(vec2(mod(lon, 6.2832) - 3.1416, (n.y - 0.35) * 2.6) * vec2(1.0, 1.4));
        return mix(c, vec3(0.80, 0.18, 0.10), smoothstep(0.55, 0.30, spot));
    }
    if (i == 5) return mix(vec3(0.70, 0.52, 0.25), vec3(0.98, 0.88, 0.58), sin(n.y * 14.0 + fbm(m)) * 0.5 + 0.5);
    if (i == 6) return mix(vec3(0.30, 0.78, 0.80), vec3(0.65, 0.95, 0.92), fbm(vec2(n.y * 5.0, lon * 0.3)));
    return mix(vec3(0.06, 0.12, 0.65), vec3(0.25, 0.50, 0.98), fbm(vec2(lon * 0.6, n.y * 6.0)));
}

vec3 sphere(vec3 bg, vec2 p, vec3 L, vec3 albedo, float R) {
    float d = length(p), aa = 1.3 / R;
    if (d > 1.0 + aa) return bg;
    vec3 n = vec3(p, sqrt(max(1.0 - d * d, 0.0)));
    float light = smoothstep(-0.15, 0.9, dot(n, L));
    return mix(bg, albedo * (0.08 + 1.05 * light), smoothstep(1.0 + aa, 1.0 - aa, d));
}

vec3 planet(vec3 col, vec2 px, int i, float t) {
    vec4 P = planetData(i);
    float ang = P.w + 6.2832 * t / P.z;
    vec2 pos = sunPos() + orbit(P.x) * vec2(cos(ang), sin(ang));
    float R = 1.3 * P.y * TOTAL.y / 1440.0;
    vec2 p = (px - pos) / R;
    if (dot(p, p) > 25.0) return col;

    vec3 L = normalize(vec3(normalize(sunPos() - pos), 0.55 - 0.45 * sin(ang)));
    float d = length(p);
    vec3 halo = i == 2 ? vec3(0.2, 0.5, 1.0) : i == 1 ? vec3(0.9, 0.6, 0.2) : i == 6 ? vec3(0.2, 0.8, 0.8) : vec3(0.2, 0.3, 0.8);
    if (i == 1 || i == 2 || i >= 6) col += halo * exp(-max(d - 1.0, 0.0) * 7.0) * 0.30 * step(0.98, d);
    if (d < 1.05) {
        vec3 n = vec3(p, sqrt(max(1.0 - d * d, 0.0)));
        col = sphere(col, p, L, surface(i, n, atan(n.x, n.z) + t * 0.12), R);
    }
    if (i == 5) {  // anneaux
        float c = cos(0.35), s = sin(0.35);
        vec2 q = mat2(c, -s, s, c) * p;
        float r = length(q * vec2(1.0, 3.4));
        float ring = smoothstep(1.30, 1.38, r) * smoothstep(2.35, 2.25, r);
        ring *= 0.4 + 0.6 * noise(vec2(r * 20.0, 0.5));
        ring *= 1.0 - 0.85 * smoothstep(1.76, 1.80, r) * smoothstep(1.92, 1.88, r);
        if (q.y < 0.0 && d < 1.0) ring = 0.0;  // arriere de l'anneau cache
        col = mix(col, mix(vec3(0.85, 0.68, 0.45), vec3(0.75, 0.70, 0.85), smoothstep(1.7, 2.2, r)), ring * 0.85);
    }
    if (i == 2) {  // Lune
        float m = t * 0.55;
        vec2 lp = pos + vec2(cos(m), 0.45 * sin(m)) * R * 2.3;
        vec2 u = (px - lp) / (R * 0.28);
        if (sin(m) > 0.0 || d > 1.0) col = sphere(col, u, L, vec3(0.75, 0.73, 0.70), R * 0.28);
    }
    return col;
}

vec3 orbits(vec3 col, vec2 px) {
    vec2 rel = px - sunPos();
    for (int i = 0; i < 8; i++) {
        vec2 ab = orbit(planetData(i).x);
        float e = length(rel / ab);
        float dist = abs(e - 1.0) * e / max(length(rel / (ab * ab)), 1e-6);
        vec3 tint = 0.5 + 0.5 * cos(6.2832 * (float(i) / 8.0 + vec3(0.0, 0.33, 0.67)));
        col += tint * exp(-dist * dist / 1.2) * 0.16;
    }
    return col;
}

// Ceinture d'asteroides entre Mars et Jupiter
vec3 belt(vec3 col, vec2 px, float t) {
    vec2 ab = orbit(1.0);
    vec2 u = (px - sunPos()) / ab;
    float r = length(u);
    if (abs(r - 0.47) > 0.04) return col;
    vec2 q = vec2((atan(u.y, u.x) - t * 0.012) * 0.47 * ab.x, (r - 0.47) * ab.y * 3.0);
    vec2 id = floor(q / 9.0);
    if (hash(id) > 0.30) return col;
    vec2 c = (id + 0.2 + 0.6 * vec2(hash(id + 3.0), hash(id + 8.0))) * 9.0;
    float fade = smoothstep(0.04, 0.015, abs(r - 0.47));
    return col + vec3(0.62, 0.52, 0.42) * exp(-dot(q - c, q - c) / 1.6) * fade * (0.3 + 0.7 * hash(id + 5.0));
}

vec3 sun(vec3 col, vec2 px, float t) {
    float R = TOTAL.y * 0.075;
    vec2 p = (px - sunPos()) / R;
    float d = length(p);
    float a = atan(p.y, p.x);
    vec2 dir = vec2(cos(a), sin(a));
    float rays = 0.65 + 0.7 * noise(dir * 7.0 + vec2(t * 0.15, d * 0.6 - t * 0.3));
    float out_d = max(d - 1.0, 0.0);
    col += (vec3(1.0, 0.55, 0.12) * exp(-out_d * 3.2) * 0.85 * rays + vec3(0.9, 0.25, 0.10) * exp(-out_d * 0.9) * 0.22);
    if (d < 1.05) {
        float g = fbm(p * 5.0 + vec2(fbm(p * 3.0 + t * 0.12), -t * 0.08));
        vec3 surf = mix(vec3(1.0, 0.42, 0.03), vec3(1.0, 0.96, 0.62), smoothstep(0.25, 0.75, g));
        surf = mix(surf, vec3(1.0, 0.35, 0.05), pow(min(d, 1.0), 4.0) * 0.7);
        col = mix(col, surf, smoothstep(1.02, 0.98, d));
    }
    return col;
}

vec4 hook() {
    float t = heure();
    vec2 px = ORIGIN + HOOKED_pos * SIZE;
    vec3 col = NEBULA_tex(HOOKED_pos).rgb;

    col += stars(px, 23.0, 0.20, 0.8, 1.0, t) * 0.55;
    col += stars(px + 311.0, 67.0, 0.22, 1.3, 2.5, t) * 0.85;
    col += stars(px + 977.0, 211.0, 0.25, 2.2, 5.0, t);

    col = orbits(col, px);
    col = belt(col, px, t);
    // derriere le Soleil, puis le Soleil, puis devant
    for (int i = 0; i < 8; i++) {
        vec4 P = planetData(i);
        if (sin(P.w + 6.2832 * t / P.z) < 0.0) col = planet(col, px, i, t);
    }
    col = sun(col, px, t);
    for (int i = 0; i < 8; i++) {
        vec4 P = planetData(i);
        if (sin(P.w + 6.2832 * t / P.z) >= 0.0) col = planet(col, px, i, t);
    }

    col += (hash(px + fract(t)) - 0.5) / 255.0;
    return vec4(col, 1.0);
}
