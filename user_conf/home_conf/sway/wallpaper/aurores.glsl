// Aurores sur une planete gelee : voiles verts et violets, relief sombre, deux lunes
//#commun
// Un voile : bord inferieur net et ondulant, qui s'estompe vers le haut
vec3 voile(vec2 u, float base, float graine, float k, vec3 bas, vec3 haut) {
    vec2 d = ronde(k, 3.0);
    float ligne = base + 0.22 * (fbm(vec2(u.x * 0.9 + graine, 0.0) + d) - 0.5)
                       + 0.05 * sin(u.x * 3.0 + graine + tour() * k * 8.0);
    float au_dessus = ligne - u.y;
    float profil = smoothstep(-0.015, 0.02, au_dessus) * exp(-max(au_dessus, 0.0) * 5.5);
    float x = u.x + 0.10 * noise(vec2(u.x * 2.0, u.y * 1.5) + d);
    float stries = 0.35 + 0.95 * pow(noise(vec2(x * 24.0 + graine, 0.0) + d * 2.0), 2.0);
    float presence = smoothstep(0.32, 0.62, fbm(vec2(u.x * 0.6 - graine, 3.0) - d));
    return mix(bas, haut, smoothstep(0.02, 0.28, au_dessus)) * profil * stries * presence;
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec2 u = px / TOTAL.y;
    vec3 col = mix(vec3(0.004, 0.006, 0.020), vec3(0.015, 0.045, 0.085), smoothstep(0.2, 0.85, u.y));
    col += voile(u, 0.52, 1.0, 110.0, vec3(0.10, 0.95, 0.45), vec3(0.30, 0.12, 0.70)) * 0.85;
    col += voile(u, 0.40, 8.0, 80.0, vec3(0.08, 0.70, 0.60), vec3(0.55, 0.10, 0.50)) * 0.60;
    col += voile(u, 0.66, 15.0, 140.0, vec3(0.25, 0.85, 0.30), vec3(0.10, 0.30, 0.55)) * 0.45;
    return vec4(col, 1.0);
}

//--- scene ---
//#commun
vec3 lune(vec3 col, vec2 px, vec2 c, float R, vec3 teinte, vec2 lumiere) {
    vec2 p = (px - c) / R;
    float d = length(p);
    col += teinte * exp(-max(d - 1.0, 0.0) * 4.0) * 0.07;
    if (d > 1.02) return col;
    float z = sqrt(max(1.0 - d * d, 0.0));
    float eclaire = smoothstep(-0.1, 0.5, dot(vec3(p, z), normalize(vec3(lumiere, 0.35))));
    float relief = 0.65 + 0.6 * fbm(p * 3.5 + teinte.xy * 10.0);
    return mix(col, teinte * relief * (0.05 + eclaire), smoothstep(1.02, 0.98, d));
}

// Ligne de crete : bruit a une dimension, replie pour former des pics
float crete(float x, float graine) {
    float v = 0.0, a = 0.55;
    for (int i = 0; i < 4; i++) {
        float c = floor(x);
        float n = mix(hash(vec2(c, graine)), hash(vec2(c + 1.0, graine)), x - c);
        v += a * (1.0 - abs(2.0 * n - 1.0));
        x = x * 2.3 + 11.0;
        a *= 0.47;
    }
    return v;
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec2 u = px / TOTAL.y;
    vec3 aurore = fond(pos);
    vec3 col = aurore;
    float voilee = 1.0 - clamp(dot(aurore, vec3(0.3, 0.8, 0.3)) * 2.0, 0.0, 0.75);
    col += (etoiles(px, 27.0, 0.20, 0.8) * 0.6 + etoiles(px + 311.0, 113.0, 0.25, 1.4)) * voilee;
    col = lune(col, px, vec2(TOTAL.x * 0.20, TOTAL.y * 0.20), TOTAL.y * 0.065, vec3(0.78, 0.82, 0.92), vec2(-0.8, -0.3));
    col = lune(col, px, vec2(TOTAL.x * 0.72, TOTAL.y * 0.13), TOTAL.y * 0.028, vec3(0.90, 0.60, 0.45), vec2(-0.6, 0.4));

    // trois plans de relief, du plus lointain au plus proche
    if (u.y > 0.52) {  // rien au-dessus : inutile de calculer
        vec3 lueur = fond(vec2(pos.x, 0.45));
        for (int i = 0; i < 3; i++) {
            float n = float(i);
            float y = 0.83 + 0.07 * n - (0.24 - 0.06 * n) * (crete(u.x * (2.2 + n * 0.9), 3.0 + 9.0 * n) - 0.35);
            if (u.y > y) {
                float prof = u.y - y;
                float neige = smoothstep(0.045, 0.0, prof - 0.03 * noise(u * 40.0)) * (1.0 - 0.3 * n);
                vec3 roche = vec3(0.016, 0.028, 0.050) * (1.0 - 0.35 * n);
                col = roche + lueur * (0.07 - 0.025 * n) + (vec3(0.07, 0.11, 0.18) + lueur * 0.30) * neige;
            }
        }
    }
    return vec4(grain(col), 1.0);
}
