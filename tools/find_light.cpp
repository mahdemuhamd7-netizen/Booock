// Finds and checks the layouts of the great lighthouse (book 5). g++ -O2 -o /tmp/fl tools/find_light.cpp
//   fl find SEED TRIES HOLDERS FLAMES WALLS DOOR SECONDS [ICE]    a layout with a long shortest answer and no dead end
//   fl check DOOR < map                              the shortest answer of one layout, and whether he can be stuck
// A map is five lines: upper floor, upper walls, lower floor, lower walls, holders+flames.
//   floor: '#' always there, 's' there while lit, '.' nothing.  walls: '|' there while lit, '+' the steps up.
//   last line: COLUMNxLEVEL ones, the first FLAMES of them burning, the last DOOR of them the door's own lanterns.
//   ice: 'i' a floor and 'I' a wall and 'S' the steps up that a flame within HEAT melts for good, a whole run at once; 'r' a load that
//   comes down for good to be a floor once a flame burns in the rope's holder ("rope H" on a sixth line).
//   "dish COLUMNxLEVEL ...": copper dishes, each facing left at first. One that any light reaches throws a light of its
//   own, DISH wide, FAR columns to the way it faces; turned, it goes left, over (the other level), right.
//   "statue COLUMN": a stone on the floor that holds the 'G' walls open while the statue stands on it. The statue
//   walks to and fro over that stretch of '#' and stops wherever light falls on it.
//   A map may have more storeys, two lines each from the top one down; its lanterns are then on the top one.
//   "clue COLUMNxLEVEL ...": drawings that must all be read, each while light falls on it. `find ... tall` looks
//   for four storeys with a clue on each. WIDE=1 fl check lets a long fall carry him further than it should.
// A flame lights only from a holder; what it lit is gone the moment it is taken.
#include <bits/stdc++.h>
using namespace std;
const int N = 30;
const double CELL = 70, R = 300, FLAME = 70, UP = 210, HEAT = 170, DISH = 230;
const int FAR = 7;
struct Map { string f[4], w[4]; vector<pair<int,int>> h; int k; int rope = -1, plate = -1; vector<pair<int,int>> d, clue; };      // level 0 is the lower
typedef bitset<4 * N> Set;
struct World { bool floor[4][N], wall[4][N], up[4][N]; };
int DOOR = 1, L = 2;                                   // how many flames the door asks for

struct Light { double x, y, r; };
typedef vector<Light> Lights;                    // y counts up from the lower floor
bool on(const Lights& a, double x, double y, double r = 1e9) {
    for (auto& s : a) { double dx = x - s.x, dy = y - s.y, q = min(r, s.r); if (dx * dx + dy * dy <= q * q) return true; }
    return false;
}
int turned(int turns, int i) { while (i--) turns /= 3; return turns % 3; }
Lights lights(const Map& m, int mask, int turns, bool dishes = true) {
    Lights a;
    for (size_t i = 0; i < m.h.size(); i++) if (mask >> i & 1) a.push_back({(m.h[i].first + .5) * CELL, m.h[i].second * UP + FLAME, R});
    if (!dishes) return a;
    vector<char> used(m.d.size(), 0);
    for (bool more = true; more;) {
        more = false;
        for (size_t i = 0; i < m.d.size(); i++) if (!used[i] && on(a, (m.d[i].first + .5) * CELL, m.d[i].second * UP + FLAME)) {
            int t = turned(turns, i), l = t == 1 ? 1 - m.d[i].second : m.d[i].second;
            a.push_back({(m.d[i].first + .5 + (t - 1) * FAR) * CELL, l * UP + FLAME, DISH});
            used[i] = 1; more = true;
        }
    }
    return a;
}
struct Ice { int f[4][N], w[4][N], n = 1; };          // which of the things done for good each cell of ice is; 0 is the rope
Ice ice(const Map& m) {
    Ice g;
    for (int l = 0; l < L; l++) for (int c = 0; c < N; c++) {
        g.f[l][c] = m.f[l][c] != 'i' ? -1 : c && g.f[l][c - 1] >= 0 ? g.f[l][c - 1] : g.n++;
        g.w[l][c] = m.w[l][c] != 'I' && m.w[l][c] != 'S' ? -1 : g.n++;
    }
    return g;
}
int heat(const Map& m, const Ice& g, int mask) {
    int done = m.rope >= 0 && mask >> m.rope & 1;
    Lights a = lights(m, mask, 0, false);
    for (int l = 0; l < L; l++) for (int c = 0; c < N; c++) {
        double x = (c + .5) * CELL;
        if (g.f[l][c] >= 0 && on(a, x, l * UP, HEAT)) done |= 1 << g.f[l][c];
        if (g.w[l][c] >= 0 && on(a, x, l * UP + 100, HEAT)) done |= 1 << g.w[l][c];
    }
    return done;
}
World world(const Map& m, const Ice& g, const Lights& a, int done, bool held) {
    World o;
    for (int l = 0; l < L; l++) for (int c = 0; c < N; c++) {
        double x = (c + .5) * CELL;
        o.floor[l][c] = m.f[l][c] == '#' || (m.f[l][c] == 's' && on(a, x, l * UP)) || (m.f[l][c] == 'r' && done & 1) || (g.f[l][c] >= 0 && !(done >> g.f[l][c] & 1));
        o.wall[l][c] = (m.w[l][c] == '|' && on(a, x, l * UP + 100)) || (m.w[l][c] == 'G' && !held) || (m.w[l][c] == 'I' && !(done >> g.w[l][c] & 1));
    }
    for (int l = 0; l < L; l++) for (int c = 0; c < N; c++) o.up[l][c] = m.w[l][c] == '+' || (m.w[l][c] == 'S' && !(done >> g.w[l][c] & 1));
    for (int l = 1; l < L; l++) for (int c = 0; c < N; c++) if (o.wall[l - 1][c]) o.floor[l][c] = true;   // its top can be stood on
    return o;
}
const bool WIDE = getenv("WIDE");
template <class F> void steps(const Map& m, const World& o, int i, bool* pit, F got) {
    int l = i / N, c = i % N;
    auto go = [&](int l2, int c2) { if (c2 >= 0 && c2 < N && o.floor[l2][c2] && !o.wall[l2][c2]) got(l2 * N + c2); };
    if (l + 1 < L && o.up[l][c]) go(l + 1, c);
    auto fall = [&](int c2) { int d = l - 1; while (d >= 0 && !o.floor[d][c2]) d--; if (d >= 0) go(d, c2); return d; };
    if (l) fall(c);
    if (l && c < 4) go(0, 0);                       // off the open end, to the way in
    for (int s = -1; s <= 1; s += 2) {
        bool shut = false;
        for (int k = 1; k <= 6; k++) {
            int c2 = c + s * k;
            if (c2 < 0 || c2 >= N) break;
            shut = shut || o.wall[l][c2];
            if (l && k <= 4 && !shut) fall(c2);     // off the gallery and down
            if (WIDE && l > 1 && k > 4 && !shut && !o.floor[l - 1][c2]) fall(c2);      // a long fall carries further
            if (shut || k > 4) { if (!WIDE || shut) break; continue; }
            if (k <= 3) go(l, c2);
            if (pit && !o.floor[l][c2] && (l ? fall(c2) < 0 : true)) *pit = true;
        }
    }
}
// every cell he can come to from `from`; pit says a fall was open to him
Set flood(const Map& m, const World& o, const Set& from, bool* pit = nullptr) {
    int st[4 * N], n = 0; Set out;
    for (int i = 0; i < L * N; i++) if (from[i]) out[i] = 1, st[n++] = i;
    while (n) steps(m, o, st[--n], pit, [&](int j) { if (!out[j]) out[j] = 1, st[n++] = j; });
    return out;
}
int cell(const Map& m, int i) { return m.h[i].second * N + m.h[i].first; }
const int CAP = 400000;
struct Res { int len = -1; bool dead = false, stuck = false; int states = 0, done = 0, turns = 0, high = 0; vector<string> way; };
struct St { int mask, hand, turns, done, held, at, read = 0; long long key() const { return (((((long long)read * 4096 + mask) * 81 + turns) * 128 + done) * 2 + held) * 64 + at * 2 + hand; } };
// Each act is one use of the button: a flame taken (-h), set (+h), a dish turned (dN), a clue read (cN); * says the statue was caught on its stone.
Res solve(const Map& m, bool stray = true) {       // stray: also look at every place he might wander to
    int n = m.h.size(), D = m.d.size(), Q = m.clue.size(), X = ((1 << DOOR) - 1) << (n - DOOR);
    Ice g = ice(m); Res r;
    int from = m.plate, to = m.plate;
    if (from >= 0) { while (from && m.f[0][from - 1] == '#') from--; while (to < N - 1 && m.f[0][to + 1] == '#') to++; }
    auto dark = [&](const Lights& a) { for (int c = from; c <= to; c++) if (on(a, (c + .5) * CELL, 40)) return false; return true; };
    auto spot = [&](int i) { return i < n ? cell(m, i) : i < n + D ? m.d[i - n].second * N + m.d[i - n].first : i < n + D + Q ? m.clue[i - n - D].second * N + m.clue[i - n - D].first : 0; };
    vector<St> all; unordered_map<long long, int> seen; vector<int> dist, par; vector<string> how; vector<vector<int>> back;
    auto add = [&](St s, int p, string w) {
        s.done |= heat(m, g, s.mask);
        auto f = seen.find(s.key()); int id;
        if (f == seen.end()) { id = all.size(); seen[s.key()] = id; all.push_back(s); dist.push_back(p < 0 ? 0 : dist[p] + 1); par.push_back(p); how.push_back(w); back.push_back({}); }
        else id = f->second;
        if (p >= 0) back[id].push_back(p);
    };
    add({(1 << m.k) - 1, 0, 0, 0, 0, n + D + Q}, -1, "");
    vector<int> goals;
    for (int id = 0; id < (int)all.size() && id < CAP; id++) {
        St s = all[id];
        if ((s.mask & X) == X && s.read == (1 << Q) - 1) { goals.push_back(id); continue; }
        Lights a = lights(m, s.mask, s.turns);
        World o = world(m, g, a, s.done, s.held);
        Set b; b[spot(s.at)] = 1;
        Set can = flood(m, o, b);
        for (int l = r.high + 1; l < L; l++) for (int c = 0; c < N; c++) if (can[l * N + c]) r.high = l;
        auto use = [&](int i) { if (i < n) return (s.mask >> i & 1) != s.hand; if (i < n + D) return true; auto [c, l] = m.clue[i - n - D]; return !(s.read >> (i - n - D) & 1) && on(a, (c + .5) * CELL, l * UP + 100); };
        if (stray) for (int i = 0; i < L * N; i++) if (can[i]) {     // wherever he strays, something to use or a fall is in reach
            Set y; y[i] = 1; bool pit = false; Set z = flood(m, o, y, &pit);
            bool ok = pit; for (int h = 0; h < n + D + Q; h++) if (use(h) && z[spot(h)]) ok = true;
            if (!ok) r.stuck = true;
        }
        bool was = m.plate >= 0 && dark(a);
        for (int i = 0; i < n + D + Q; i++) if (use(i) && can[spot(i)]) {
            St t = s; t.at = i; string w;
            if (i < n) { t.mask ^= 1 << i; t.hand ^= 1; w = (s.hand ? "+" : "-") + to_string(i); }
            else if (i >= n + D) { t.read |= 1 << (i - n - D); w = "c" + to_string(i - n - D); }
            else { int p = 1; for (int q = n; q < i; q++) p *= 3; t.turns += turned(s.turns, i - n) == 2 ? -2 * p : p; w = "d" + to_string(i - n); }
            t.held = 0;
            if (m.plate >= 0 && on(lights(m, t.mask, t.turns), (m.plate + .5) * CELL, 40)) {
                if (s.held) t.held = 1;
                else if (was || (getenv("LUCK") && !on(a, (m.plate + .5) * CELL, 40))) { St c = t; c.held = 1; add(c, id, w + "*"); }
            }
            add(t, id, w);
        }
    }
    r.states = all.size();
    if (goals.empty() || r.states >= CAP) { r.dead = true; return r; }
    r.len = dist[goals[0]]; r.done = all[goals[0]].done;
    for (int s = goals[0]; par[s] >= 0; s = par[s]) { r.way.push_back(how[s]); r.turns += how[s][0] == 'd'; }
    reverse(r.way.begin(), r.way.end());
    vector<char> good(all.size(), 0); vector<int> st = goals; for (int x : goals) good[x] = 1;
    while (!st.empty()) { int s = st.back(); st.pop_back(); for (int b : back[s]) if (!good[b]) good[b] = 1, st.push_back(b); }
    r.dead = count(good.begin(), good.end(), 0) > 0;
    return r;
}
void show(const Map& m, const Res& r) {
    for (int l = L - 1; l >= 0; l--) printf("%s\n%s\n", m.f[l].c_str(), m.w[l].c_str());
    printf("%d", m.k); for (auto& h : m.h) printf(" %dx%d", h.first, h.second);
    if (m.rope >= 0) printf("\nrope %d", m.rope);
    if (m.d.size()) { printf("\ndish"); for (auto& d : m.d) printf(" %dx%d", d.first, d.second); }
    if (m.clue.size()) { printf("\nclue"); for (auto& d : m.clue) printf(" %dx%d", d.first, d.second); }
    if (m.plate >= 0) printf("\nstatue %d", m.plate);
    printf("\n# len %d dead %d stuck %d states %d :", r.len, r.dead, r.stuck, r.states);
    for (auto& a : r.way) printf(" %s", a.c_str());
    puts("");
}
mt19937 rng;
int rnd(int n) { return rng() % n; }
bool fit(const Map& m) {
    int n = m.h.size();
    auto put = m.h; put.insert(put.end(), m.d.begin(), m.d.end());
    for (int i = 0; i < (int)put.size(); i++) {
        auto [c, l] = put[i];
        if (m.f[l][c] != '#' || m.w[l][c] != ' ' || (l == 1 && string("|IG").find(m.w[0][c]) != string::npos)) return false;
        for (int j = 0; j < i; j++) if (put[j].second == l && abs(put[j].first - c) < 3) return false;
    }
    for (int i = n - DOOR; i < n; i++) if (m.h[i].first < N - 6) return false;
    if (m.plate >= 0) {                                  // the statue needs a stretch to walk, with nothing standing on its stone
        int a = m.plate, b = a;
        if (m.f[0][a] != '#') return false;
        while (a && m.f[0][a - 1] == '#') a--; while (b < N - 1 && m.f[0][b + 1] == '#') b++;
        if (b - a < 5 || b - a > 11 || m.plate - a < 2 || b - m.plate < 2) return false;
        for (int c = a; c <= b; c++) if (string("|IG").find(m.w[0][c]) != string::npos) return false;
        for (auto& h : put) if (h.second == 0 && abs(h.first - m.plate) < 2) return false;
    }
    int up = 0;
    for (int c = 0; c < N; c++) {
        if (m.w[1][c] == 'S') return false;
        if (m.w[0][c] == '+' || m.w[0][c] == 'S') { up++; if (m.f[0][c] != '#' || m.f[1][c] != '#' || m.w[1][c] != ' ') return false; if (c && m.w[0][c - 1] != ' ') return false; }
        for (int l = 0; l < L; l++) if ((m.w[l][c] == '|' || m.w[l][c] == 'I' || m.w[l][c] == 'G') && (m.f[l][c] != '#' || (c && m.w[l][c - 1] != ' '))) return false;
    }
    for (int c = 0; c < 3; c++) if (m.f[0][c] != '#' || m.w[0][c] != ' ' || m.f[1][c] != '.') return false;
    for (int c = N - 6; DOOR == 2 && c < N; c++) if (m.f[0][c] != '#' || m.w[0][c] != ' ') return false;
    for (int l = 0; l < L; l++) {                       // nothing in crumbs: every run of a kind is two cells or more
        int run = 1;
        for (int c = 1; c <= N; c++) { if (c < N && m.f[l][c] == m.f[l][c - 1]) { run++; continue; } if (run < 2) return false; run = 1; }
    }
    Ice g = ice(m);
    int loads = 0, steps = count(m.w[0].begin(), m.w[0].end(), 'S');
    for (int l = 0; l < L; l++) for (int c = 0; c < N; c++) loads += m.f[l][c] == 'r' && (!c || m.f[l][c - 1] != 'r');
    if (loads > 2 || (m.rope >= 0 && steps > 2)) return false;
    return up <= 3 && g.n < 7 && !heat(m, g, (1 << m.k) - 1);          // nothing gone before he comes
}
// four storeys, the lanterns at the top, a clue on each: the finale
bool tall_fit(const Map& m) {
    auto put = m.h; put.insert(put.end(), m.clue.begin(), m.clue.end());
    for (int i = 0; i < (int)put.size(); i++) {
        auto [c, l] = put[i];
        if (c < 1 || m.f[l][c] != '#' || m.w[l][c] != ' ' || (l && m.w[l - 1][c] == '|')) return false;
        for (int j = 0; j < i; j++) if (put[j].second == l && abs(put[j].first - c) < 3) return false;
    }
    for (int l = 0; l < L; l++) {
        int up = 0, run = 1;
        for (int c = 0; c < N; c++) {
            if (c && m.w[l][c] != ' ' && m.w[l][c - 1] != ' ') return false;
            if (m.w[l][c] == '+') { up++; if (l == L - 1 || m.f[l][c] != '#' || m.f[l + 1][c] != '#' || m.w[l + 1][c] != ' ') return false; }
            if (m.w[l][c] == '|' && m.f[l][c] != '#') return false;
            if (l < 1 ? c < 3 && (m.f[l][c] != '#' || m.w[l][c] != ' ') : c < 3 && m.f[l][c] != '.') return false;
            if (l == L - 1 && c >= N - 3 * DOOR && (m.f[l][c] != '#' || m.w[l][c] != ' ' || m.w[l - 1][c] != ' ')) return false;
            if (l == L - 1 && c >= N - 3 * DOOR) for (int q = 0; q < l; q++) if (m.w[q][c] == '+') return false;
        }
        for (int c = 1; c <= N; c++) { if (c < N && m.f[l][c] == m.f[l][c - 1]) { run++; continue; } if (run < 2) return false; run = 1; }
        if (up > 2) return false;
    }
    return true;
}
void tall(int tries, int H, int K, int WALLS, time_t end) {
    L = 4; Map best; double top = -1;
    while (time(0) < end) {
        Map m; m.k = K;
        do {
            for (int l = 0; l < L; l++) {
                m.f[l] = ""; m.w[l] = string(N, ' ');
                while ((int)m.f[l].size() < N) m.f[l] += string(2 + rnd(4), "##ss."[rnd(5)]);
                m.f[l].resize(N); for (int c = 0; c < 3; c++) m.f[l][c] = l ? '.' : '#';
            }
            for (int c = N - 3 * DOOR; c < N; c++) m.f[L - 1][c] = '#';
            for (int l = 0; l < L - 1; l++) { int c = 3 + rnd(N - 6); if (m.f[l][c] == '#' && m.f[l + 1][c] == '#') m.w[l][c] = '+'; }
            m.h.clear(); for (int i = 0; i < H - DOOR; i++) m.h.push_back({1 + rnd(i < K ? 10 : N - 3), i < K ? 0 : rnd(L)});
            for (int i = DOOR; i--;) m.h.push_back({N - 2 - 3 * i, L - 1});
        } while (!tall_fit(m));
        double cur = -9, heat = 1.5; time_t stop = min(end, time(0) + 25);
        for (int t = 0; t < tries && time(0) < stop; t++, heat *= 1 - 3.0 / tries) {
            Map o = m;
            for (int e = 1 + rnd(3); e--;) switch (rnd(4)) {
                case 0: { int l = rnd(L), a = 3 + rnd(N - 4); char k = "#s."[rnd(3)]; for (int c = a, w = 2 + rnd(3); w-- && c < N; c++) o.f[l][c] = k; break; }
                case 1: { int i = rnd(H - DOOR); o.h[i] = {1 + rnd(N - 2), i < K ? 0 : rnd(L)}; break; }
                case 2: { int l = rnd(L - 1), c = 3 + rnd(N - 4); o.w[l][c] = o.w[l][c] == ' ' ? '+' : ' '; break; }
                case 3: { if (!WALLS) break; int l = rnd(L), c = 3 + rnd(N - 4); o.w[l][c] = o.w[l][c] == ' ' ? '|' : ' '; break; }
            }
            int walls = 0; for (int l = 0; l < L; l++) walls += count(o.w[l].begin(), o.w[l].end(), '|');
            if (!tall_fit(o) || walls > WALLS) continue;
            Res r = solve(o, false);
            double s = -9;
            if (r.len > 0) {
                set<int> used; for (auto& a : r.way) used.insert(atoi(a.c_str() + 1));
                set<int> on; for (int i : used) on.insert(o.h[i].second);
                s = r.len * 0.5 + 0.4 * ((int)used.size() - H) + (int)on.size() - L - 3 * r.dead;
            } else if (r.states < CAP) {                 // no way yet: the higher he can come, the nearer
                s = -8 + r.high;
            }
            if (s > top && !r.dead && r.len > 0) {
                Map q = o; Res z; z.len = -1; Map keep;      // and where the clues lie, so as to make it longest
                for (int k = 0; k < 25; k++) {
                    q.clue.clear(); for (int l = 0; l < L; l++) q.clue.push_back({1 + rnd(N - 2), l});
                    if (!tall_fit(q)) continue;
                    Res y = solve(q, false); if (y.len > z.len && !y.dead) z = y, keep = q;
                }
                if (z.len > 0 && !solve(keep).stuck) { double f = s + (z.len - r.len - 4) * 0.5; if (s > top || f > top) top = s, best = keep, fprintf(stderr, "%.1f len %d with clues %d\n", s, r.len, z.len); }
                else s -= 2;
            }
            if (s >= cur || exp((s - cur) / heat) > rnd(1000) / 1000.0) { m = o; cur = s; }
        }
    }
    if (best.clue.size()) show(best, solve(best)); else puts("none");
}
int main(int n, char** v) {
    if (string(v[1]) == "check") {
        DOOR = atoi(v[2]);
        Map m; vector<string> rows; while (!isdigit(cin.peek())) { rows.push_back(""); getline(cin, rows.back()); }
        L = rows.size() / 2; for (int l = 0; l < L; l++) m.f[l] = rows[2 * (L - 1 - l)], m.w[l] = rows[2 * (L - 1 - l) + 1];
        cin >> m.k; int c, l; char x; while (cin >> c >> x >> l) m.h.push_back({c, l});
        cin.clear(); string word, line;
        while (getline(cin, line)) {
            stringstream p(line); p >> word;
            if (line[0] == '#' || line.empty()) continue;
            if (word == "rope") p >> m.rope; else if (word == "statue") p >> m.plate; else if (word == "dish") while (p >> c >> x >> l) m.d.push_back({c, l}); else if (word == "clue") while (p >> c >> x >> l) m.clue.push_back({c, l});
        }
        for (int l = 0; l < L; l++) m.f[l].resize(N, ' '), m.w[l].resize(N, ' ');
        show(m, solve(m));
        return 0;
    }
    rng.seed(atoi(v[2])); int tries = atoi(v[3]), H = atoi(v[4]), K = atoi(v[5]), WALLS = atoi(v[6]); DOOR = atoi(v[7]); time_t end = time(0) + atoi(v[8]); string kind = n > 9 ? v[9] : ""; bool ICE = kind == "ice"; int DISHES = kind.substr(0, 4) == "dish" ? 1 + (kind.size() > 4) : 0; bool STATUE = kind == "statue"; char wall = ICE ? 'I' : STATUE ? 'G' : '|';
    if (kind == "tall") { tall(tries, H, K, WALLS, end); return 0; }
    Map best; double top = -1;
    for (int round = 0; round < 99 && time(0) < end; round++) {
        Map m; m.k = K;
        do {
            for (int l = 0; l < L; l++) { m.f[l] = ""; m.w[l] = string(N, ' '); while ((int)m.f[l].size() < N) m.f[l] += string(2 + rnd(4), l ? "#s.."[rnd(4)] : "##ss."[rnd(5)]); m.f[l].resize(N); }
            if (rnd(2)) { m.f[0] = "###"; while ((int)m.f[0].size() < N) m.f[0] += string(3 + rnd(3), "s."[rnd(5) == 0]) + string(2 + rnd(2), '#'); m.f[0].resize(N); }
            for (int c = 0; c < 3; c++) m.f[0][c] = '#', m.f[1][c] = '.';
            for (int c = N - 6; c < N; c++) m.f[0][c] = '#';
            for (int k = 0; k < 2; k++) { int c = 3 + rnd(N - 6); if (m.f[0][c] == '#' && m.f[1][c] == '#') m.w[0][c] = '+'; }
            m.h.clear(); for (int i = 0; i < H - 1; i++) m.h.push_back({i < K ? 1 + rnd(10) : 3 + rnd(N - 7), rnd(2)});
            m.h.push_back({N - 2, 0}); if (DOOR == 2) m.h[H - 2] = {N - 5, 0};
            if (ICE) m.rope = K + rnd(H - K - DOOR);
            m.d.clear(); for (int i = 0; i < DISHES; i++) m.d.push_back({4 + rnd(N - 12), rnd(2)});
            if (STATUE) m.plate = 5 + rnd(N - 12);
        } while (!fit(m));
        double cur = -1; double heat = 1.5;
        for (int t = 0; t < tries && time(0) < end; t++, heat *= 1 - 3.0 / tries) {
            Map o = m;
            for (int e = 1 + rnd(3); e--;) switch (rnd(4 + (DISHES || STATUE))) {
                case 4: { if (STATUE) o.plate = 5 + rnd(N - 12); else o.d[rnd(DISHES)] = {3 + rnd(N - 8), rnd(2)}; break; }
                case 0: { int l = rnd(2), a = l ? 3 + rnd(N - 4) : 3 + rnd(N - 9); char k = (ICE ? "#s.iir" : "#s.")[rnd(ICE ? 6 : 3)]; for (int c = a, w = 2 + rnd(3); w-- && c < (l ? N : N - 6); c++) o.f[l][c] = k; break; }
                case 1: { int i = rnd(H - DOOR); o.h[i] = {1 + rnd(N - 5), rnd(2)}; break; }
                case 2: { int c = 3 + rnd(N - 6); o.w[0][c] = o.w[0][c] == ' ' ? "+S"[ICE && rnd(2)] : ' '; break; }
                case 3: { if (!WALLS) break; int l = rnd(2), c = 3 + rnd(N - 6); o.w[l][c] = o.w[l][c] == ' ' ? wall : ' '; break; }
            }
            int walls = 0; for (int l = 0; l < L; l++) walls += count(o.w[l].begin(), o.w[l].end(), wall);
            if (!fit(o) || walls > WALLS) continue;
            Res r = solve(o, false);
            double s = -9;
            if (r.len > 0) {
                set<int> used; for (auto& a : r.way) if (a[0] != 'd') used.insert(atoi(a.c_str() + 1));
                s = r.len * 0.5 + 0.4 * ((int)used.size() - H) + 0.01 * min(r.states, 60) - 3 * r.dead;
                if (WALLS && !ICE && !STATUE) {                               // the walls must be what makes it long
                    Map b = o; b.w[1] = string(N, ' '); for (char& c : b.w[0]) if (c == '|') c = ' ';
                    int plain = solve(b, false).len;
                    if (plain > 0) s += min(3, (r.len - plain) / 2) - 2;
                }
                if (ICE) {                                 // the rope must be needed, and the ice both used and lost
                    Map b = o; b.rope = -1; int plain = solve(b, false).len;
                    s += plain < 0 ? 3 : min(2, (plain - r.len) / 2);
                    s += 1.5 * min(2, __builtin_popcount(r.done >> 1));
                    b = o; for (int l = 0; l < L; l++) { for (char& c : b.f[l]) if (c == 'i') c = '.'; for (char& c : b.w[l]) if (c == 'I' || c == 'S') c = ' '; }
                    s += 2 * min<int>(1, count(o.w[0].begin(), o.w[0].end(), 'S'));
                    plain = solve(b, false).len;
                    s += plain < 0 ? 2 : min(2, abs(plain - r.len) / 2);
                }
                if (DISHES) { Map b = o; b.d.clear(); s += (solve(b, false).len < 0 ? 3 : 0) + min(3, r.turns); }
                if (STATUE) {
                    Map b = o; b.plate = -1; s += solve(b, false).len < 0 ? 3 : 0;      // no statue: the gates stay shut
                    int held = 0; for (auto& a : r.way) held += a.back() == '*';
                    s += 2 * min(2, held);
                }
                if (s > top && !r.dead) { if (solve(o).stuck) s -= 2.5; else { top = s; best = o; } }
            }
            if (s >= cur || exp((s - cur) / heat) > rnd(1000) / 1000.0) { m = o; cur = s; }
        }
    }
    show(best, solve(best));
}
