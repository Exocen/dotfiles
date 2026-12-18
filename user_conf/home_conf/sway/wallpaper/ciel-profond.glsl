// Ciel profond, tres sobre : etoiles en parallaxe et de rares cometes lentes
//#commun
vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec3 col = vec3(0.003, 0.004, 0.011);
    float y = (px.y - TOTAL.y * 0.55) / TOTAL.y - 0.20 * sin(TAU * px.x / TOTAL.x + 2.0);
    col += vec3(0.085, 0.085, 0.145) * exp(-y * y * 22.0) * smoothstep(0.30, 0.82, fbm(px / 260.0 + ronde(20.0, 0.4)));
    col += vec3(0.030, 0.012, 0.050) * pow(fbm(px / 800.0 + 17.0), 3.0) * 2.0;
    return vec4(col, 1.0);
}

//--- scene ---
//#commun
// Couche qui defile : motif periodique de 512 cases, `n` motifs parcourus par cycle
vec3 couche(vec2 px, float cell, float density, float radius, float n) {
    float largeur = 512.0 * cell;
    px.x += fract(T / CYCLE * n) * largeur;
    vec2 id = floor(px / cell);
    vec2 cle = vec2(mod(id.x, 512.0), id.y);
    if (hash(cle) > density) return vec3(0);
    vec2 c = (id + 0.2 + 0.6 * vec2(hash(cle + 17.0), hash(cle + 41.0))) * cell;
    float d = length(px - c);
    float twinkle = 0.75 + 0.25 * sin(T * (0.5 + 2.0 * hash(cle + 5.0)) + TAU * hash(cle + 9.0));
    vec3 tint = mix(vec3(0.62, 0.74, 1.0), vec3(1.0, 0.83, 0.62), hash(cle + 3.0));
    return tint * (exp(-d * d / (radius * radius)) + 0.10 * exp(-d / (radius * 2.5))) * twinkle
           * (0.35 + 0.65 * hash(cle + 23.0));
}

// Une comete : tete diffuse et queue courbe, qui traverse en `duree` secondes
vec3 comete(vec2 px, float fois, float decalage, float duree, vec3 teinte) {
    float periode = CYCLE / fois;
    float n = floor(T / periode);
    float u = (mod(T, periode) - decalage) / duree;
    if (u < 0.0 || u > 1.0) return vec3(0);
    float sens = hash(vec2(n, fois)) < 0.5 ? 1.0 : -1.0;
    float h = 0.12 + 0.45 * hash(vec2(fois, n));
    vec2 tete = vec2((sens > 0.0 ? u : 1.0 - u) * (TOTAL.x + 800.0) - 400.0, TOTAL.y * (h + 0.22 * u));
    vec2 dir = normalize(vec2(sens * (TOTAL.x + 800.0), TOTAL.y * 0.22));
    vec2 rel = px - tete;
    float arriere = -dot(rel, dir);
    float cote = dot(rel, vec2(-dir.y, dir.x)) - 0.0004 * arriere * arriere * sens;
    float largeur = 3.0 + 0.09 * max(arriere, 0.0);
    float queue = exp(-cote * cote / (largeur * largeur)) * exp(-max(arriere, 0.0) / 130.0) * step(0.0, arriere);
    float noyau = exp(-dot(rel, rel) / 10.0) + 0.3 * exp(-length(rel) / 9.0);
    return teinte * (noyau + 0.55 * queue) * smoothstep(0.0, 0.06, u) * smoothstep(1.0, 0.94, u);
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec3 col = fond(pos);
    col += couche(px, 21.0, 0.18, 0.8, 2.0) * 0.75;
    col += couche(px + 311.0, 61.0, 0.22, 1.3, 3.0) * 1.1;
    col += couche(px + 977.0, 193.0, 0.30, 2.3, 4.0) * 1.3;
    col += comete(px, 96.0, 3.0, 70.0, vec3(0.65, 0.85, 1.0));
    col += comete(px, 41.0, 150.0, 90.0, vec3(0.75, 1.0, 0.82));
    return vec4(grain(col), 1.0);
}
