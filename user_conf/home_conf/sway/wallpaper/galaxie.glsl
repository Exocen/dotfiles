// Galaxie spirale vue de biais, qui tourne lentement (un tour en 23 minutes)
//#commun
// Repere du disque : centre entier sur un ecran, incline, puis en rotation
vec2 disque(vec2 px) {
    float dx = TOTAL.x > 2.5 * TOTAL.y ? -0.3 * TOTAL.y : 0.0;
    vec2 p = (px - vec2(TOTAL.x * 0.5 + dx, TOTAL.y * 0.52)) / (TOTAL.y * 0.82);
    p = mat2(0.95, -0.31, 0.31, 0.95) * p;
    p.y /= 0.46;
    float a = -tour() * 12.0;
    return mat2(cos(a), sin(a), -sin(a), cos(a)) * p;
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec2 p = disque(px);
    float r = length(p);
    float theta = atan(p.y, p.x);
    vec3 col = vec3(0.006, 0.007, 0.017);
    col += mix(vec3(0.02, 0.08, 0.14), vec3(0.10, 0.02, 0.12), noise(px / 900.0))
           * pow(fbm(px / 620.0 + 3.0), 3.0) * 1.4;

    float trouble = fbm(p * 3.0 + 4.0);
    float bras = pow(0.5 + 0.5 * cos(2.0 * theta - 7.0 * log(r + 0.05) + 2.2 * (trouble - 0.5)), 2.5);
    float fade = exp(-r * r * 0.9);
    vec3 teinte = mix(vec3(1.0, 0.72, 0.42), vec3(0.30, 0.46, 1.0), smoothstep(0.12, 0.75, r));
    col += teinte * fade * (0.10 + 0.75 * bras * (0.4 + fbm(p * 9.0)));
    // poussieres sombres le long des bras, nebuleuses roses
    col *= 1.0 - 0.55 * bras * fade * smoothstep(0.48, 0.72, fbm(p * 6.0 + 11.0)) * smoothstep(0.1, 0.3, r);
    col += vec3(0.9, 0.18, 0.45) * bras * fade * pow(smoothstep(0.55, 0.85, fbm(p * 7.0 + 23.0)), 2.0) * 1.2;
    col += vec3(1.0, 0.86, 0.62) * (exp(-r * r * 38.0) + 0.25 * exp(-r * 5.0));
    return vec4(col, 1.0);
}

//--- scene ---
//#commun
vec2 disque(vec2 px) {
    float dx = TOTAL.x > 2.5 * TOTAL.y ? -0.3 * TOTAL.y : 0.0;
    vec2 p = (px - vec2(TOTAL.x * 0.5 + dx, TOTAL.y * 0.52)) / (TOTAL.y * 0.82);
    p = mat2(0.95, -0.31, 0.31, 0.95) * p;
    p.y /= 0.46;
    float a = -tour() * 12.0;
    return mat2(cos(a), sin(a), -sin(a), cos(a)) * p;
}

vec4 image() {
    vec2 px = ORIGIN + pos * SIZE;
    vec3 col = fond(pos);
    col += etoiles(px, 29.0, 0.18, 0.8) * 0.5;
    col += etoiles(px + 311.0, 131.0, 0.22, 1.5);

    // etoiles de la galaxie, entrainees par la rotation
    vec2 p = disque(px);
    float r = length(p);
    if (r < 1.6) {
        vec2 q = p * 150.0;
        vec2 id = floor(q);
        float bras = 0.5 + 0.5 * cos(2.0 * atan(p.y, p.x) - 7.0 * log(r + 0.05));
        if (hash(id) < 0.22 * exp(-r * r * 1.2) * (0.3 + bras)) {
            vec2 d = q - id - 0.3 - 0.4 * vec2(hash(id + 3.0), hash(id + 7.0));
            d.y *= 0.55;
            col += mix(vec3(1.0, 0.85, 0.65), vec3(0.65, 0.78, 1.0), smoothstep(0.2, 0.7, r))
                   * exp(-dot(d, d) * 28.0) * (0.35 + 0.65 * hash(id + 9.0));
        }
    }
    return vec4(grain(col), 1.0);
}
