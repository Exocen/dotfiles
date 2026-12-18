// Vue depuis l'orbite terrestre : villes la nuit, lever de Soleil toutes les 5 minutes,
// passage d'une station
//#commun
vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec3 col = vec3(0.004, 0.005, 0.012);
    float y = (px.y - TOTAL.y * 0.30) / TOTAL.y - 0.22 * sin(TAU * px.x / TOTAL.x * 0.5 + 0.4);
    float bande = exp(-y * y * 30.0);
    col += vec3(0.13, 0.12, 0.17) * bande * smoothstep(0.32, 0.80, fbm(px / 230.0 + 40.0));
    col += vec3(0.04, 0.02, 0.09) * pow(fbm(px / 700.0 + 9.0), 2.0);
    return vec4(col, 1.0);
}

//--- scene ---
//#commun
float noise3(vec3 p) {
    vec3 i = floor(p), f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    vec2 a = i.xy + i.z * vec2(37.0, 17.0), dz = vec2(37.0, 17.0);
    float bas = mix(mix(hash(a), hash(a + vec2(1, 0)), f.x),
                    mix(hash(a + vec2(0, 1)), hash(a + vec2(1, 1)), f.x), f.y);
    a += dz;
    float haut = mix(mix(hash(a), hash(a + vec2(1, 0)), f.x),
                     mix(hash(a + vec2(0, 1)), hash(a + vec2(1, 1)), f.x), f.y);
    return mix(bas, haut, f.z);
}

float fbm3(vec3 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 3; i++) {
        v += a * noise3(p);
        p = p * 2.03 + 7.1;
        a *= 0.5;
    }
    return v;
}

// Station : mat horizontal, modules et panneaux solaires
float boite(vec2 p, vec2 b) {
    vec2 d = abs(p) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

vec3 station(vec3 col, vec2 px, float jour) {
    float periode = CYCLE / 140.0;
    float u = mod(T, periode) / 45.0;
    if (u > 1.0) return col;
    vec2 c = vec2(mix(-150.0, TOTAL.x + 150.0, u), TOTAL.y * (0.34 - 0.10 * sin(3.14159 * u)));
    vec2 p = mat2(0.99, -0.14, 0.14, 0.99) * (px - c);
    if (abs(p.x) > 90.0 || abs(p.y) > 60.0) return col;
    float mat_ = boite(p, vec2(62.0, 1.5));
    float corps = min(boite(p, vec2(7.0, 17.0)), boite(p - vec2(0.0, 9.0), vec2(19.0, 5.0)));
    vec2 q = vec2(abs(p.x) - 44.0, abs(p.y) - 21.0);
    float panneaux = boite(vec2(abs(q.x) - 7.0, q.y), vec2(5.0, 17.0));
    float eclat = 0.35 + 0.65 * jour;
    col = mix(col, vec3(0.75, 0.76, 0.80) * eclat, smoothstep(1.0, -0.5, min(mat_, corps)));
    vec3 cellules = mix(vec3(0.55, 0.36, 0.12), vec3(0.95, 0.70, 0.28), step(0.5, fract(p.y / 5.0))) * eclat;
    col = mix(col, cellules, smoothstep(1.0, -0.5, panneaux));
    float feu = step(0.9, fract(T * 0.7));
    return col + vec3(1.0, 0.1, 0.1) * feu * exp(-dot(p - vec2(63, 0), p - vec2(63, 0)) / 9.0);
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec3 ciel = fond(pos);
    ciel += etoiles(px, 27.0, 0.20, 0.8) * 0.55 + etoiles(px + 311.0, 97.0, 0.22, 1.3);

    // planete : cercle immense dont le sommet affleure au tiers inferieur
    float fleche = 0.20 * TOTAL.y;
    float R = TOTAL.x * TOTAL.x / (8.0 * fleche);
    vec2 centre = vec2(TOTAL.x * 0.5, TOTAL.y * 0.64 + R);
    vec2 rel = px - centre;
    float dist = length(rel);
    float h = (dist - R) / TOTAL.y;  // altitude au-dessus de l'horizon

    // cycle jour / nuit de 5 minutes : le Soleil se leve derriere l'horizon
    float s = fract(T / (CYCLE / 56.0));
    float jour = smoothstep(0.55, 0.72, s) * smoothstep(0.99, 0.86, s);
    float aube = smoothstep(0.45, 0.60, s) * smoothstep(0.82, 0.66, s)
               + smoothstep(0.84, 0.90, s) * smoothstep(1.0, 0.94, s);

    vec3 col = ciel * (1.0 - 0.7 * jour);
    float sx = TOTAL.x * 0.28;
    vec2 soleil = vec2(sx, centre.y - sqrt(R * R - (sx - centre.x) * (sx - centre.x))
                           - TOTAL.y * mix(-0.05, 0.16, smoothstep(0.55, 0.85, s)));
    float ds = length(px - soleil) / TOTAL.y;
    float lever = smoothstep(0.52, 0.62, s) * smoothstep(0.99, 0.88, s);
    col += vec3(1.0, 0.85, 0.55) * lever * (smoothstep(0.022, 0.018, ds) + 0.35 * exp(-ds * 14.0));
    col += vec3(1.0, 0.40, 0.10) * aube * exp(-ds * 3.5) * exp(-max(h, 0.0) * 14.0) * 1.1;
    col = station(col, px, jour);

    if (h < 0.0) {
        float fonce = clamp(-h / 0.36, 0.0, 1.0);
        float v = pow(fonce, 0.6);  // ecrase les details pres de l'horizon
        float a = atan(rel.x, -rel.y) * R / TOTAL.y * 1.6 + tour() * 240.0;
        vec3 q = vec3(cos(a / 6.0) * 6.0, sin(a / 6.0) * 6.0, v * 4.5);
        float terre = smoothstep(0.47, 0.51, fbm3(q * 1.1));
        float nuages = smoothstep(0.47, 0.72, fbm3(q * 1.9 + noise3(q * 3.0) + 20.0));
        vec3 surface = vec3(0.0);
        if (jour < 0.999) {  // nuit : villes
            vec3 nuit = vec3(0.004, 0.008, 0.020) + vec3(0.012, 0.014, 0.020) * nuages;
            float amas = smoothstep(0.50, 0.68, fbm3(q * 3.2 + 5.0)) * terre * (1.0 - nuages);
            if (amas > 0.0) {
                float points = smoothstep(0.62, 0.86, noise3(q * 38.0)) + 0.5 * smoothstep(0.6, 0.9, noise3(q * 17.0));
                nuit += vec3(1.0, 0.66, 0.25) * amas * (points * 1.6 + 0.10);
            }
            surface = nuit * (1.0 - jour);
        }
        if (jour > 0.001) {  // jour : oceans, continents, nuages
            vec3 sol = vec3(0.02, 0.10, 0.28);
            if (terre > 0.0)
                sol = mix(sol, mix(vec3(0.10, 0.22, 0.08), vec3(0.42, 0.32, 0.18), fbm3(q * 4.0)), terre);
            sol = mix(sol, vec3(0.88, 0.90, 0.95), nuages);
            surface += sol * (0.35 + 0.75 * jour) * jour;
        }
        surface += vec3(0.9, 0.35, 0.10) * aube * exp(-ds * 2.2) * (0.15 + nuages);
        surface = mix(surface, vec3(0.10, 0.30, 0.65) * (0.25 + jour), exp(-fonce * 14.0) * 0.8);
        col = mix(col, surface, smoothstep(0.0, -0.0015, h));
    }
    // atmosphere et lueur verte de haute altitude
    float a0 = exp(-abs(h) * 120.0), a1 = exp(-max(h, 0.0) * 30.0) * step(0.0, h);
    col += vec3(0.20, 0.50, 1.0) * (a0 * (0.35 + 0.65 * jour) + a1 * (0.10 + 0.45 * jour));
    col += vec3(0.10, 0.55, 0.30) * exp(-pow((h - 0.045) * 190.0, 2.0)) * 0.35 * (1.0 - jour);
    return vec4(grain(col), 1.0);
}
