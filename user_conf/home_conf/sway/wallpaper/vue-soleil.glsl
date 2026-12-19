// Deux passes : le fond (quart de resolution, car flou) puis la scene.
// Fournis par space-wallpaper : T (heure en s), pos (0..1, origine en haut),
// ORIGIN et SIZE (cet ecran), TOTAL (tous les ecrans), fond(pos) dans la scene,
// SEED (0..1, tire a chaque lancement), LOOPS (rebouclages de T), nom(i, p) : texte i
// de la ligne ci-dessous (`*` : NOMS_INVENTES noms inventes).
//#noms Mercure Vénus Terre Mars Jupiter Saturne Uranus Neptune *

float hash(vec2 p) {
    // calcul entier : un hash en virgule flottante laisse des traits dans le bruit
    uvec2 q = floatBitsToUint(p);
    q ^= q >> 16u;
    uint h = (q.x * 1597334673u) ^ (q.y * 3812015801u);
    h = (h ^ (h >> 16u)) * 2246822519u;
    return float((h ^ (h >> 13u)) >> 8u) / 16777216.0;
}

float noise(vec2 p) {
    vec2 i = floor(p), f = p - i;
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

vec4 image() {
    // tout ce qui bouge ici est periodique sur le cycle de l'heure : pas de saut
    float w = 6.2831853 * T / 16777.216;
    vec2 px = ORIGIN + pos * SIZE;
    vec2 q = px / 800.0;
    vec2 drift = vec2(cos(w * 10.0), sin(w * 10.0)) * 0.35;

    vec2 warp = vec2(fbm(q + drift), fbm(q + vec2(5.2, 1.3) - drift));
    float cloud = fbm(q + 1.8 * warp);
    float hue = fbm(q * 0.55 + 9.0);
    float hue2 = fbm(q * 0.7 + 31.0 + warp);
    vec3 neb = mix(vec3(0.02, 0.30, 0.34), vec3(0.42, 0.05, 0.38), smoothstep(0.38, 0.56, hue));
    neb = mix(neb, vec3(0.50, 0.20, 0.03), smoothstep(0.52, 0.68, hue2));
    neb = mix(neb, vec3(0.06, 0.12, 0.48), smoothstep(0.50, 0.34, hue2));
    vec3 col = vec3(0.006, 0.007, 0.018);
    col += neb * pow(smoothstep(0.34, 0.85, cloud), 2.0) * 0.75;

    // Voie lactee : une bande qui fait le tour du panorama
    float y = (px.y - TOTAL.y * 0.5) / TOTAL.y - 0.28 * sin(6.2831853 * px.x / TOTAL.x + 1.0);
    float band = exp(-y * y * 28.0);
    col += vec3(0.20, 0.18, 0.24) * band * smoothstep(0.30, 0.80, fbm(px / 212.0 + 40.0));
    col *= 1.0 - 0.55 * exp(-y * y * 300.0) * smoothstep(0.40, 0.70, fbm(px / 132.0 + 7.0));
    return vec4(col, 1.0);
}

//--- scene ---

float hash(vec2 p) {
    // calcul entier : un hash en virgule flottante laisse des traits dans le bruit
    uvec2 q = floatBitsToUint(p);
    q ^= q >> 16u;
    uint h = (q.x * 1597334673u) ^ (q.y * 3812015801u);
    h = (h ^ (h >> 16u)) * 2246822519u;
    return float((h ^ (h >> 13u)) >> 8u) / 16777216.0;
}

float noise(vec2 p) {
    vec2 i = floor(p), f = p - i;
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

const float TAU = 6.2831853;
const float CYCLE = 16777.216;  // duree de la boucle de T, en secondes

struct Planet {
    float turns;  // tours d'orbite par cycle (entier : pas de saut au rebouclage)
    float phase;
    float incl;   // inclinaison de la trajectoire (fraction de la hauteur)
    float node;   // ou la trajectoire traverse le milieu
    float ecc;    // excentricite : vitesse et taille varient
    float radius; // pour 1440 px de haut
    float tilt;   // inclinaison de l'axe, vue a l'ecran (radians)
    float pitch;  // axe penche vers nous
    float spin;   // rotation sur soi-meme par cycle, negatif = retrograde
};

// La planete 8 change a chaque passage, quand elle est hors champ. Sa vitesse reste
// fixe : c'est elle qui determine le numero du passage.
const float GUEST_TURNS = 23.0;
float guestPass;  // numero du passage en cours, calcule dans image()

// Tirage numero k de ce passage, entre a et b
float rnd(float k, float a, float b) { return mix(a, b, hash(vec2(SEED + guestPass, k))); }
float rndSign(float k) { return rnd(k, 0.0, 1.0) < 0.5 ? -1.0 : 1.0; }
vec3 rndColor(float k) { return 0.5 + 0.5 * cos(rnd(k, 0.0, TAU) + vec3(0.0, 2.1, 4.2)); }
bool rndRings() { return rnd(12.0, 0.0, 1.0) < 0.5; }

Planet planetData(int i) {
    if (i == 8) return Planet(GUEST_TURNS, TAU * SEED, rnd(3.0, 0.05, 0.30),
                              rnd(4.0, 0.0, TAU), 0.0, rnd(6.0, 30.0, 120.0),
                              rnd(7.0, -0.7, 0.7), rndSign(8.0) * rnd(9.0, 0.12, 0.45),
                              rndSign(10.0) * floor(rnd(11.0, 150.0, 900.0)));
    if (i == 0) return Planet(84.0, 0.3, 0.30, 0.4, 0.206, 24.0, 0.02, 0.10, 200.0);    // Mercure
    if (i == 1) return Planet(47.0, 2.1, 0.15, 2.0, 0.007, 44.0, 0.05, -0.45, -125.0);  // Venus
    if (i == 2) return Planet(30.0, 4.0, 0.08, 4.4, 0.017, 50.0, -0.41, 0.35, 450.0);   // Terre
    if (i == 3) return Planet(19.0, 5.2, 0.19, 1.1, 0.093, 34.0, 0.44, 0.20, 430.0);     // Mars
    if (i == 4) return Planet(10.0, 1.2, 0.11, 5.4, 0.049, 140.0, -0.05, 0.15, 950.0);  // Jupiter
    if (i == 5) return Planet(6.0, 3.3, 0.24, 3.0, 0.056, 105.0, 0.47, 0.45, 850.0);   // Saturne
    if (i == 6) return Planet(4.0, 0.9, 0.06, 0.0, 0.046, 68.0, 1.71, 0.25, -550.0);   // Uranus
    return Planet(3.0, 2.7, 0.27, 4.9, 0.010, 64.0, -0.49, -0.25, 600.0);              // Neptune
}

// Largeur du tour complet (360 degres) : plus large que les ecrans, les planetes
// entrent et sortent du champ
float pano() {
    return max(2.2 * TOTAL.x, 5.0 * TOTAL.y);
}

// Angle du milieu de la partie hors champ, ou la planete 8 change
float hidden() { return TAU * 0.5 * (TOTAL.x / pano() + 1.0); }

// Ecart horizontal le plus court : le panorama fait le tour (360 degres)
float wrapx(float dx) {
    return mod(dx + 0.5 * pano(), pano()) - 0.5 * pano();
}

vec3 surface(int i, vec3 n, float lon) {
    vec2 m = vec2(lon * 2.0, n.y * 3.0);
    if (i == 8) {
        vec3 dark = rndColor(20.0) * 0.45, light = mix(rndColor(21.0), vec3(1.0), 0.35);
        float kind = rnd(22.0, 0.0, 3.0);
        m += rnd(23.0, 0.0, 50.0);
        if (kind < 1.0)  // gazeuse
            return mix(dark, light, sin(n.y * rnd(24.0, 8.0, 20.0) + 2.5 * fbm(m)) * 0.5 + 0.5);
        if (kind < 2.0)  // voilee de nuages
            return mix(dark, light, smoothstep(0.2, 0.8, fbm(m + 2.0 * fbm(m))));
        vec3 c = mix(dark, light, smoothstep(0.48, 0.56, fbm(m * 1.3)));  // oceans, poles
        return mix(c, vec3(0.95), smoothstep(0.80, 0.90, abs(n.y)));
    }
    if (i == 0) return mix(vec3(0.25, 0.23, 0.22), vec3(0.70, 0.66, 0.61), fbm(m * 2.5));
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
        float spot = length(vec2(mod(lon, TAU) - 3.1416, (n.y - 0.35) * 2.6) * vec2(1.0, 1.4));
        return mix(c, vec3(0.80, 0.18, 0.10), smoothstep(0.55, 0.30, spot));
    }
    if (i == 5) return mix(vec3(0.70, 0.52, 0.25), vec3(0.98, 0.88, 0.58), sin(n.y * 14.0 + fbm(m)) * 0.5 + 0.5);
    if (i == 6) return mix(vec3(0.30, 0.78, 0.80), vec3(0.70, 0.96, 0.93), fbm(vec2(n.y * 7.0, lon * 0.8)));
    return mix(vec3(0.05, 0.10, 0.62), vec3(0.28, 0.55, 1.0), fbm(vec2(lon * 0.9, n.y * 6.0)));
}

// Sphere eclairee de face : la lumiere vient de l'observateur (le Soleil)
vec3 sphere(vec3 bg, vec2 p, vec3 albedo, float R) {
    float d = length(p), aa = 1.3 / R;
    if (d > 1.0 + aa) return bg;
    float z = sqrt(max(1.0 - d * d, 0.0));
    return mix(bg, albedo * (0.18 + 0.92 * pow(z, 0.6)), smoothstep(1.0 + aa, 1.0 - aa, d));
}

// Satellite en orbite ; k = tours par cycle, incline de `roll`
vec3 moon(vec3 col, vec2 rel, float R, float dist, float size, float k, float roll, vec3 tint, bool front, float w) {
    float a = w * k + dist * 7.0;
    if ((sin(a) > 0.0) != front) return col;
    vec2 o = mat2(cos(roll), sin(roll), -sin(roll), cos(roll)) * vec2(cos(a) * dist, sin(a) * dist * 0.22);
    return sphere(col, (rel - o * R) / (size * R), tint, size * R);
}

vec3 moons(vec3 col, int i, vec2 rel, float R, bool front, float w) {
    if (i == 2) col = moon(col, rel, R, 2.4, 0.27, 400.0, -0.3, vec3(0.75, 0.73, 0.70), front, w);
    if (i == 4) {
        col = moon(col, rel, R, 1.45, 0.075, 750.0, -0.05, vec3(0.95, 0.85, 0.35), front, w);
        col = moon(col, rel, R, 1.80, 0.065, 475.0, -0.05, vec3(0.90, 0.92, 0.95), front, w);
        col = moon(col, rel, R, 2.30, 0.095, 300.0, -0.05, vec3(0.65, 0.58, 0.50), front, w);
        col = moon(col, rel, R, 2.95, 0.085, 175.0, -0.05, vec3(0.45, 0.42, 0.40), front, w);
    }
    if (i == 5) col = moon(col, rel, R, 3.0, 0.09, 210.0, 0.47, vec3(0.95, 0.68, 0.30), front, w);
    if (i == 8) {  // de 0 a 2 lunes, au-dela des anneaux
        float count = rnd(30.0, 0.0, 3.0), roll = planetData(8).tilt;
        if (count > 1.0) col = moon(col, rel, R, 2.6, rnd(31.0, 0.08, 0.16), floor(rnd(32.0, 250.0, 450.0)),
                                    roll, mix(rndColor(33.0), vec3(0.8), 0.6), front, w);
        if (count > 2.0) col = moon(col, rel, R, 3.1, rnd(34.0, 0.06, 0.12), floor(rnd(35.0, 120.0, 240.0)),
                                    roll, mix(rndColor(36.0), vec3(0.8), 0.6), front, w);
    }
    return col;
}

// Angle sur l'orbite : plus vite au perihelie
float orbit(Planet P, float w) {
    float M = w * P.turns + P.phase;
    return M + 2.0 * P.ecc * sin(M);
}

float orbitX(float a) { return fract(a / TAU) * pano(); }

vec3 planet(vec3 col, vec2 px, int i, float w) {
    Planet P = planetData(i);
    float M = w * P.turns + P.phase;
    float a = orbit(P, w);
    vec2 pos = vec2(orbitX(a), TOTAL.y * (0.5 + P.incl * sin(a - P.node)));
    float R = P.radius * TOTAL.y / 1440.0 * (1.0 + 1.5 * P.ecc * cos(M));
    vec2 rel = vec2(wrapx(px.x - pos.x), px.y - pos.y);
    if (abs(rel.x) > 3.4 * R || abs(rel.y) > 3.4 * R) return col;

    col = moons(col, i, rel, R, false, w);
    float c = cos(P.tilt), s = sin(P.tilt);
    vec2 p = mat2(c, -s, s, c) * rel / R;  // repere de l'axe de la planete
    float d = length(p);
    if (i == 1 || i == 2 || i >= 6) {
        vec3 halo = i == 1 ? vec3(0.9, 0.6, 0.2) : i == 6 ? vec3(0.2, 0.8, 0.8) : i == 8 ? rndColor(21.0) : vec3(0.2, 0.45, 1.0);
        col += halo * exp(-max(d - 1.0, 0.0) * 7.0) * 0.30 * step(0.98, d);
    }
    if (d < 1.05) {
        vec3 n = vec3(p, sqrt(max(1.0 - d * d, 0.0)));
        float cp = cos(P.pitch), sp = sin(P.pitch);
        n.yz = vec2(cp * n.y - sp * n.z, sp * n.y + cp * n.z);
        col = sphere(col, p, surface(i, n, atan(n.x, n.z) + w * P.spin), R);
    }
    if (i == 5 || i == 6 || (i == 8 && rndRings())) {  // anneaux, dans le plan de l'equateur
        float open_ = max(abs(sin(P.pitch)), 0.12);
        float r = length(p * vec2(1.0, 1.0 / open_));
        float ring = i != 6
            ? smoothstep(1.30, 1.38, r) * smoothstep(2.35, 2.25, r) * (0.4 + 0.6 * noise(vec2(r * 20.0, 0.5)))
              * (1.0 - 0.85 * smoothstep(1.76, 1.80, r) * smoothstep(1.92, 1.88, r))
            : exp(-pow((r - 1.75) * 22.0, 2.0)) * 0.6;
        if (p.y * P.pitch < 0.0 && d < 1.0) ring = 0.0;  // arriere cache
        vec3 tint = i == 5 ? mix(vec3(0.85, 0.68, 0.45), vec3(0.75, 0.70, 0.85), smoothstep(1.7, 2.2, r)) : vec3(0.6, 0.75, 0.8);
        if (i == 8) tint = mix(rndColor(25.0), vec3(0.8), 0.5);
        col = mix(col, tint, ring * 0.85);
    }
    return moons(col, i, rel, R, true, w);
}

// Ceinture d'asteroides : une bande ondulee tout autour
vec3 belt(vec3 col, vec2 px, float w) {
    float a = TAU * px.x / pano();
    for (int layer = 0; layer < 2; layer++) {
        float k = layer == 0 ? 14.0 : 12.0;
        float cell = layer == 0 ? 13.0 : 29.0;
        float cells = floor(pano() / cell);
        float y = px.y - TOTAL.y * (0.5 + 0.13 * sin(a - 2.4));
        vec2 q = vec2(fract(px.x / pano() - w * k / TAU) * cells, y / cell);
        vec2 id = floor(q);
        float spread = exp(-pow(y / (TOTAL.y * 0.055), 2.0));
        if (hash(id + 71.0 * float(layer)) > 0.28 * spread) continue;
        vec2 d = (q - id - 0.25 - 0.5 * vec2(hash(id + 3.0), hash(id + 8.0))) * cell;
        float size = 0.8 + float(layer) + hash(id + 5.0);
        col += vec3(0.50, 0.42, 0.34) * exp(-dot(d, d) / size) * (0.3 + 0.7 * hash(id + 11.0));
    }
    return col;
}

// Noms en bas de l'ecran, chacun sous sa planete ; ceux qui se croisent s'empilent
vec3 names(vec3 col, vec2 px, float w) {
    float u = SIZE.y / 1440.0;
    float up = (ORIGIN.y + SIZE.y - px.y) / u - 16.0;  // hauteur depuis le bas
    if (up < 0.0 || up > 9.0 * 32.0) return col;
    float x[9], row[9];
    for (int i = 0; i < 9; i++) {
        x[i] = orbitX(orbit(planetData(i), w));
        row[i] = 0.0;
        for (int j = 0; j < i; j++)
            row[i] = max(row[i], (row[j] + 1.0) * smoothstep(250.0, 170.0, abs(wrapx(x[i] - x[j])) / u));
        vec2 p = vec2(wrapx(px.x - x[i]) / u / 192.0 + 0.5, 1.0 - (up / 32.0 - row[i]));
        int text = i < 8 ? i : 8 + int(mod(guestPass, float(NOMS_INVENTES)));
        col = mix(col, vec3(0.85, 0.90, 1.0), 0.8 * nom(text, p));
    }
    return col;
}

vec4 image() {
    float t = T;
    float w = TAU * t / CYCLE;
    guestPass = floor((w * GUEST_TURNS - hidden()) / TAU + SEED) + LOOPS * GUEST_TURNS + 1.0;
    vec2 px = ORIGIN + pos * SIZE;
    vec3 col = fond(pos).rgb;

    // etoiles fixes, elles scintillent seulement
    col += stars(px, 23.0, 0.20, 0.8, 0.0, t) * 0.55;
    col += stars(px + 311.0, 67.0, 0.22, 1.3, 0.0, t) * 0.85;
    col += stars(px + 977.0, 211.0, 0.25, 2.2, 0.0, t);

    // des plus lointaines aux plus proches
    for (int i = 7; i >= 4; i--) col = planet(col, px, i, w);
    col = belt(col, px, w);
    col = planet(col, px, 3, w);
    col = planet(col, px, 8, w);  // entre Mars et la Terre, d'apres sa vitesse
    for (int i = 2; i >= 0; i--) col = planet(col, px, i, w);
    col = names(col, px, w);

    col += (hash(px + fract(t)) - 0.5) / 255.0;
    return vec4(col, 1.0);
}
