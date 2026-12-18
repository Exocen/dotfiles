// Fonctions partagees, inserees a la place de la ligne `//#commun` d'une passe
const float TAU = 6.2831853;
const float CYCLE = 16777.216;  // duree de la boucle de T (s)

// Angle qui fait un tour par cycle : avec un multiple entier, aucun saut au rebouclage
float tour() { return TAU * T / CYCLE; }

// Point qui tourne : derive de bruit sans saut (k tours par cycle, rayon r)
vec2 ronde(float k, float r) { return vec2(cos(tour() * k), sin(tour() * k)) * r; }

float hash(vec2 p) {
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
vec3 etoiles(vec2 px, float cell, float density, float radius) {
    vec2 id = floor(px / cell);
    float h = hash(id);
    if (h > density) return vec3(0);
    vec2 c = (id + 0.2 + 0.6 * vec2(hash(id + 17.0), hash(id + 41.0))) * cell;
    float d = length(px - c);
    float twinkle = 0.75 + 0.25 * sin(T * (0.6 + 2.5 * hash(id + 5.0)) + TAU * hash(id + 9.0));
    vec3 tint = mix(vec3(0.65, 0.75, 1.0), vec3(1.0, 0.85, 0.65), hash(id + 3.0));
    float glow = exp(-d * d / (radius * radius)) + 0.10 * exp(-d / (radius * 2.5));
    return tint * glow * twinkle * (0.4 + 0.6 * hash(id + 23.0));
}

vec3 grain(vec3 col) { return col + (hash(gl_FragCoord.xy + fract(T)) - 0.5) / 255.0; }
