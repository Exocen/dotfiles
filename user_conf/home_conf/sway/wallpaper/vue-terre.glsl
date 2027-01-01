// Le ciel de nuit vu de la Terre : aurores boreales, planetes lointaines qui se levent
// a gauche et se couchent a droite, avec la Lune, les etoiles et la Voie lactee.
// Fournis par space-wallpaper : T (heure en s), pos (0..1, origine en haut),
// ORIGIN et SIZE (cet ecran), TOTAL (tous les ecrans), fond(pos) dans la scene,
// SEED (0..1, tire a chaque lancement), nom(i, p) : texte i de la ligne ci-dessous.
//#noms Mercure Vénus Mars Jupiter Saturne Uranus Neptune Lune
//#fond_hz 15
//#commun
const float HORIZON = 1.02;  // juste sous l'ecran (fraction de la hauteur)

// Arc que suivent les astres : centre (xy) et rayon, du bord gauche au bord droit
vec3 arc() {
    float x = TOTAL.x * 0.5, h = TOTAL.y * (HORIZON - 0.20);
    float r = (x * x + h * h) / (2.0 * h);
    return vec3(x, TOTAL.y * 0.20 + r, r);
}

mat2 rot(float a) { return mat2(cos(a), sin(a), -sin(a), cos(a)); }

// Rideaux d'aurore : on traverse des couches d'altitude croissante. Chaque rideau est
// une ligne sinueuse vue d'en dessous, les couches empilees donnent ses rayons
vec3 aurore(vec2 u) {
    float haut = HORIZON - u.y;
    if (haut < 0.0) return vec3(0);
    float az = (u.x - 0.5 * TOTAL.x / TOTAL.y) * 0.80, el = haut * 0.85;
    vec2 dir = vec2(sin(az), cos(az)) * cos(el) / (sin(el) + 0.20);
    vec2 d1 = ronde(11.0, 9.0), d2 = ronde(-17.0, 6.0), d3 = ronde(23.0, 12.0);
    vec3 somme = vec3(0);
    const int N = 40;
    for (int i = 0; i < N; i++) {
        float h = (float(i) + 0.5) / float(N);
        vec2 p = dir * (1.0 + 0.75 * h);
        vec2 q = p * 0.85 + d1 + 0.9 * vec2(noise(p * 0.9 + d2), noise(p * 0.9 + 7.3 - d2));
        float f = 0.7 * noise(q) + 0.3 * noise(q * 2.3 + 3.0) - 0.5;
        float rideau = exp(-f * f * 520.0) + 0.13 * exp(-f * f * 45.0);
        if (rideau < 0.004) continue;
        float rayon = noise(p * 9.0 + d3);
        float presence = 0.12 + 0.88 * smoothstep(0.22, 0.52, noise(p * 0.40 - d2 * 0.5 + 20.0));
        float profil = smoothstep(0.0, 0.07, h) * exp(-h * mix(6.5, 2.2, rayon));
        vec3 teinte = mix(vec3(0.10, 1.00, 0.42), vec3(0.10, 0.62, 0.66), smoothstep(0.10, 0.42, h));
        teinte = mix(teinte, vec3(0.62, 0.16, 0.80), smoothstep(0.32, 0.80, h));
        somme += teinte * rideau * presence * profil * (0.35 + 1.1 * rayon * rayon);
    }
    somme *= 8.5 / float(N) * smoothstep(0.0, 0.14, haut);
    return somme / (1.0 + 0.35 * somme);  // les croisements ne saturent pas
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec2 u = px / TOTAL.y;
    float haut = HORIZON - u.y;
    vec3 col = mix(vec3(0.016, 0.040, 0.062), vec3(0.004, 0.007, 0.022), smoothstep(0.0, 0.55, haut));

    // Voie lactee : elle tourne avec les etoiles ; quatre bras, pour en voir toujours un
    vec3 c = arc();
    vec2 v = rot(-tour()) * (px - c.xy);
    float pas = TAU / 4.0;
    float a = atan(v.y, v.x) + 0.55 * (length(v) - c.z) / TOTAL.y;
    float y = (mod(a + SEED * TAU, pas) - 0.5 * pas) * c.z / TOTAL.y;
    y += 0.10 * (fbm(v / 420.0) - 0.5);
    float bande = exp(-y * y * 42.0);
    col += vec3(0.115, 0.110, 0.150) * bande * smoothstep(0.25, 0.80, fbm(v / 190.0 + 40.0));
    col *= 1.0 - 0.60 * exp(-y * y * 420.0) * smoothstep(0.38, 0.66, fbm(v / 120.0 + 7.0));

    return vec4(col + aurore(u), 1.0);
}

//--- scene ---
//#commun
const float HORIZON = 1.02;  // juste sous l'ecran (fraction de la hauteur)
const int LUNE = 7;

vec3 arc() {  // comme dans le fond
    float x = TOTAL.x * 0.5, h = TOTAL.y * (HORIZON - 0.20);
    float r = (x * x + h * h) / (2.0 * h);
    return vec3(x, TOTAL.y * 0.20 + r, r);
}

mat2 rot(float a) { return mat2(cos(a), sin(a), -sin(a), cos(a)); }

// --- Les astres ---

struct Astre {
    float passages;  // traversees du ciel par cycle (entier : pas de saut)
    float rayon;     // pour 1440 px de haut
    float ecart;     // distance a l'arc commun (fraction de la hauteur)
    float axe;       // inclinaison vue a l'ecran (radians)
};

Astre astre(int i) {
    if (i == 0) return Astre(9.0, 2.6, -0.050, 0.0);   // Mercure
    if (i == 1) return Astre(7.0, 5.0, 0.030, 0.0);    // Venus
    if (i == 2) return Astre(6.0, 4.0, -0.020, 0.4);   // Mars
    if (i == 3) return Astre(5.0, 10.0, 0.055, -0.3);  // Jupiter
    if (i == 4) return Astre(4.0, 8.0, -0.065, 0.45);  // Saturne
    if (i == 5) return Astre(3.0, 4.6, 0.085, 0.0);    // Uranus
    if (i == 6) return Astre(3.0, 4.2, -0.090, 0.0);   // Neptune
    return Astre(4.0, 27.0, 0.010, 0.0);               // Lune
}

// Position en pixels ; l'arc c deborde des ecrans : l'astre est couche un tiers du temps
vec2 position(int i, vec3 c, float demi) {
    float s = fract(float(i) * 0.618034 + SEED + astre(i).passages * T / CYCLE);
    float a = (2.0 * s - 1.0) * demi;
    return c.xy + (c.z + astre(i).ecart * TOTAL.y) * vec2(sin(a), -cos(a));
}

// L'air absorbe et rougit la lumiere pres de l'horizon
vec3 air(float y) {
    return mix(vec3(0.42, 0.20, 0.10), vec3(1.0), smoothstep(0.0, 0.24, HORIZON - y / TOTAL.y));
}

vec3 surface(int i, vec2 p) {
    if (i == 0) return vec3(0.72, 0.67, 0.62);
    if (i == 1) return vec3(1.00, 0.93, 0.74);
    if (i == 2) return mix(vec3(1.00, 0.46, 0.22), vec3(0.72, 0.26, 0.12), smoothstep(0.4, 0.6, noise(p * 2.0 + 5.0)));
    if (i == 3) return mix(vec3(0.70, 0.42, 0.26), vec3(1.00, 0.90, 0.72), 0.5 + 0.5 * sin(p.y * 10.0 + 0.8));
    if (i == 4) return mix(vec3(0.84, 0.66, 0.38), vec3(1.00, 0.90, 0.64), 0.5 + 0.5 * sin(p.y * 8.0));
    if (i == 5) return vec3(0.58, 0.92, 0.92);
    if (i == 6) return vec3(0.34, 0.54, 1.00);
    float mers = smoothstep(0.42, 0.62, fbm(p * 1.7 + 3.0));
    return mix(vec3(0.98, 0.96, 0.90), vec3(0.52, 0.53, 0.56), mers) * (0.85 + 0.3 * noise(p * 9.0));
}

vec3 disque(vec3 col, vec3 ciel, int i, vec2 p, float R, vec3 att) {
    float d = length(p), aa = 1.0 / R;
    if (d > 1.0 + aa) return col;
    vec3 n = vec3(p, sqrt(max(1.0 - d * d, 0.0)));
    // le Soleil est sous l'horizon, a droite : croissants pour les astres interieurs
    vec3 soleil = normalize(i == LUNE ? vec3(0.80, 0.42, -0.10) : i < 2 ? vec3(0.8, 0.4, 0.5) : vec3(0.3, 0.2, 1.0));
    float jour = smoothstep(-0.05, i == LUNE ? 0.35 : 0.6, dot(n, soleil));
    vec3 c = surface(i, p) * (jour * 1.05 + (i == LUNE ? 0.045 : 0.10));
    // l'aurore passe devant les astres : leur face sombre en prend la couleur
    return mix(col, ciel + c * att, smoothstep(1.0 + aa, 1.0 - aa, d));
}

vec3 dessine(vec3 col, vec3 ciel, vec2 px, int i, vec2 o) {
    Astre A = astre(i);
    float u = TOTAL.y / 1440.0, R = A.rayon * u;
    vec2 rel = px - o;
    float portee = i == LUNE ? 420.0 * u : 130.0 * u;
    if (abs(rel.x) > portee || abs(rel.y) > portee || o.y > HORIZON * TOTAL.y + 2.0 * R) return col;
    vec3 att = air(o.y);
    float d = length(rel);

    // eclat dans l'atmosphere, nul au bord de la portee
    vec3 lueur = i == LUNE ? vec3(0.75, 0.82, 1.0) : surface(i, vec2(0));
    float force = i == LUNE ? 0.16 : i == 1 ? 0.42 : i == 3 ? 0.30 : 0.18;
    float etendue = i == LUNE ? 75.0 * u : R * 1.7 + 2.0;
    col += lueur * att * force * exp(-max(d - R, 0.0) / etendue) * smoothstep(portee, 0.4 * portee, d);

    vec2 p = rot(-A.axe) * rel / R;
    if (i == 3)  // les quatre lunes de Galilee, alignees sur l'equateur
        for (int k = 0; k < 4; k++) {
            float a = tour() * (190.0 - 42.0 * float(k)) + float(k) * 2.3;
            vec2 m = p - vec2(cos(a) * (2.1 + 1.15 * float(k)), sin(a) * 0.10);
            col += vec3(0.95, 0.88, 0.75) * att * 0.75 * exp(-dot(m, m) * R * R / (1.1 * u * u));
        }
    float anneau = 0.0;
    if (i == 4) {
        float r = length(p * vec2(1.0, 3.2)), flou = 1.6 / R;
        anneau = smoothstep(1.35 - flou, 1.35 + flou, r) * smoothstep(2.35 + flou, 2.35 - flou, r);
        anneau *= 1.0 - 0.6 * smoothstep(0.14, 0.04, abs(r - 1.90));
        col = mix(col, vec3(0.88, 0.76, 0.56) * att, anneau * 0.85);
    }
    col = disque(col, ciel, i, p, R, att);
    if (i == 4 && p.y > 0.0) col = mix(col, vec3(0.88, 0.76, 0.56) * att, anneau * 0.85);

    vec2 t = (rel - vec2(0.0, R + 20.0 * u)) / (vec2(192.0, 32.0) * 0.72 * u) + 0.5;
    return mix(col, vec3(0.80, 0.88, 1.0) * att, 0.50 * nom(i, t));
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec3 ciel = fond(pos), col = ciel, c = arc();

    // les etoiles tournent autour du centre de l'arc et palissent derriere l'aurore
    vec2 v = rot(-tour()) * (px - c.xy);
    float voile = 1.0 - clamp(dot(ciel, vec3(0.3, 0.7, 0.3)) * 1.3, 0.0, 0.7);
    col += (etoiles(v, 21.0, 0.22, 0.75) * 0.50 + etoiles(v + 311.0, 61.0, 0.22, 1.15) * 0.80
          + etoiles(v + 977.0, 223.0, 0.28, 1.9)) * voile * air(px.y);

    float demi = atan(0.5 * TOTAL.x, c.z - TOTAL.y * (HORIZON - 0.20)) * 1.5;
    if (abs(length(v) - c.z) < 0.40 * TOTAL.y)  // tous les astres longent l'arc
        for (int i = LUNE; i >= 0; i--) col = dessine(col, ciel, px, i, position(i, c, demi));
    return vec4(grain(col), 1.0);
}
