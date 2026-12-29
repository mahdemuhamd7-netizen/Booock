// Finds and checks the layouts of the great lighthouse (book 5). g++ -O2 -o /tmp/fl tools/find_light.cpp
//   fl find SEED TRIES HOLDERS FLAMES WALLS DOOR SECONDS     a layout with a long shortest answer and no dead end
//   fl check DOOR < map                              the shortest answer of one layout, and whether he can be stuck
// A map is five lines: upper floor, upper walls, lower floor, lower walls, holders+flames.
//   floor: '#' always there, 's' there while lit, '.' nothing.  walls: '|' there while lit, '+' the steps up.
//   last line: COLUMNxLEVEL ones, the first FLAMES of them burning, the last DOOR of them the door's own lanterns.
// A flame lights only from a holder; what it lit is gone the moment it is taken.
#include <bits/stdc++.h>
using namespace std;
const int N = 30;
const double CELL = 70, R = 300, FLAME = 70, UP = 210;
struct Map { string f[2], w[2]; vector<pair<int,int>> h; int k; };      // level 0 is the lower
typedef bitset<2 * N> Set;
struct World { bool floor[2][N], wall[2][N]; };
int DOOR = 1;                                   // how many flames the door asks for

bool lit(const Map& m, int mask, double x, double y) {                   // y counts up from the lower floor
    for (size_t i = 0; i < m.h.size(); i++) if (mask >> i & 1) {
        double dx = x - (m.h[i].first + .5) * CELL, dy = y - (m.h[i].second * UP + FLAME);
        if (dx * dx + dy * dy <= R * R) return true;
    }
    return false;
}
World world(const Map& m, int mask) {
    World o;
    for (int l = 0; l < 2; l++) for (int c = 0; c < N; c++) {
        double x = (c + .5) * CELL;
        o.floor[l][c] = m.f[l][c] == '#' || (m.f[l][c] == 's' && lit(m, mask, x, l * UP));
        o.wall[l][c] = m.w[l][c] == '|' && lit(m, mask, x, l * UP + 100);
    }
    for (int c = 0; c < N; c++) if (o.wall[0][c]) o.floor[1][c] = true;   // its top can be stood on
    return o;
}
template <class F> void steps(const Map& m, const World& o, int i, bool* pit, F got) {
    int l = i / N, c = i % N;
    auto go = [&](int l2, int c2) { if (c2 >= 0 && c2 < N && o.floor[l2][c2] && !o.wall[l2][c2]) got(l2 * N + c2); };
    if (l == 0 && m.w[0][c] == '+') go(1, c);
    if (l == 1) go(0, c);
    for (int s = -1; s <= 1; s += 2) for (int k = 1; k <= 4; k++) {
        int c2 = c + s * k;
        if (c2 < 0 || c2 >= N) break;
        if (l == 1) go(0, c2);                  // off the gallery and down
        if (o.wall[l][c2]) break;
        if (k <= 3) go(l, c2);
        if (pit && !o.floor[l][c2] && !o.floor[0][c2]) *pit = true;
    }
}
// every cell he can come to from `from`; pit says a fall was open to him
Set flood(const Map& m, const World& o, const Set& from, bool* pit = nullptr) {
    int st[2 * N], n = 0; Set out;
    for (int i = 0; i < 2 * N; i++) if (from[i]) out[i] = 1, st[n++] = i;
    while (n) steps(m, o, st[--n], pit, [&](int j) { if (!out[j]) out[j] = 1, st[n++] = j; });
    return out;
}
int cell(const Map& m, int i) { return m.h[i].second * N + m.h[i].first; }
struct Res { int len = -1; bool dead = false, stuck = false; int states = 0; vector<pair<int,int>> way; };
Res solve(const Map& m, bool stray = true) {       // stray: also look at every place he might wander to
    int n = m.h.size(), X = ((1 << DOOR) - 1) << (n - DOOR), S = 1 << n;
    vector<World> W(S); vector<char> have(S, 0);
    auto wd = [&](int k) -> World& { if (!have[k]) { W[k] = world(m, k); have[k] = 1; } return W[k]; };
    Res r;
    int start = ((1 << m.k) - 1) * (n + 1) + n;          // at n: the way in
    map<int, int> dist; map<int, pair<int, pair<int,int>>> from; map<int, vector<int>> back;
    queue<int> q; q.push(start); dist[start] = 0;
    vector<int> goals;
    while (!q.empty()) {
        int s = q.front(); q.pop();
        int mask = s / (n + 1), at = s % (n + 1);
        if ((mask & X) == X) { goals.push_back(s); continue; }
        World& o = wd(mask);
        Set a; a[at == n ? 0 : cell(m, at)] = 1;
        if (!o.floor[a[0] || at == n ? 0 : m.h[at].second][at == n ? 0 : m.h[at].first]) continue;
        Set can = flood(m, o, a);
        if (stray) for (int i = 0; i < 2 * N; i++) if (can[i]) {     // wherever he strays, a flame or a fall is in reach
            Set b; b[i] = 1; bool pit = false; Set z = flood(m, o, b, &pit);
            bool ok = pit; for (int h = 0; h < n; h++) if (mask >> h & 1 && z[cell(m, h)]) ok = true;
            if (!ok) r.stuck = true;
        }
        for (int h = 0; h < n; h++) if (mask >> h & 1 && can[cell(m, h)]) {
            int rest = mask & ~(1 << h);
            World& e = wd(rest);
            Set b; b[cell(m, h)] = 1;
            Set z = flood(m, e, b);
            if (stray) for (int i = 0; i < 2 * N; i++) if (z[i]) {
                Set y; y[i] = 1; bool pit = false; Set v = flood(m, e, y, &pit);
                bool ok = pit; for (int t = 0; t < n; t++) if (!(rest >> t & 1) && v[cell(m, t)]) ok = true;
                if (!ok) r.stuck = true;
            }
            for (int t = 0; t < n; t++) if (t != h && !(rest >> t & 1) && z[cell(m, t)]) {
                int s2 = (rest | 1 << t) * (n + 1) + t;
                back[s2].push_back(s);
                if (!dist.count(s2)) { dist[s2] = dist[s] + 1; from[s2] = {s, {h, t}}; q.push(s2); }
            }
        }
    }
    r.states = dist.size();
    if (goals.empty()) { r.dead = true; return r; }
    r.len = dist[goals[0]];
    for (int s = goals[0]; s != start; s = from[s].first) r.way.push_back(from[s].second);
    reverse(r.way.begin(), r.way.end());
    set<int> good(goals.begin(), goals.end()); vector<int> st = goals;
    while (!st.empty()) { int s = st.back(); st.pop_back(); for (int b : back[s]) if (good.insert(b).second) st.push_back(b); }
    r.dead = good.size() != dist.size();
    return r;
}
void show(const Map& m, const Res& r) {
    printf("%s\n%s\n%s\n%s\n", m.f[1].c_str(), m.w[1].c_str(), m.f[0].c_str(), m.w[0].c_str());
    printf("%d", m.k); for (auto& h : m.h) printf(" %dx%d", h.first, h.second);
    printf("\n# len %d dead %d stuck %d states %d :", r.len, r.dead, r.stuck, r.states);
    for (auto& a : r.way) printf(" %d>%d", a.first, a.second);
    puts("");
}
mt19937 rng;
int rnd(int n) { return rng() % n; }
bool fit(const Map& m) {
    int n = m.h.size();
    for (int i = 0; i < n; i++) {
        auto [c, l] = m.h[i];
        if (m.f[l][c] != '#' || m.w[l][c] != ' ' || (l == 1 && m.w[0][c] == '|')) return false;
        for (int j = 0; j < i; j++) if (m.h[j].second == l && abs(m.h[j].first - c) < 3) return false;
    }
    for (int i = n - DOOR; i < n; i++) if (m.h[i].first < N - 6) return false;
    int up = 0;
    for (int c = 0; c < N; c++) {
        if (m.w[0][c] == '+') { up++; if (m.f[0][c] != '#' || m.f[1][c] != '#' || m.w[1][c] != ' ') return false; if (c && m.w[0][c - 1] != ' ') return false; }
        for (int l = 0; l < 2; l++) if (m.w[l][c] == '|' && (m.f[l][c] != '#' || (c && m.w[l][c - 1] == '|'))) return false;
    }
    for (int c = 0; c < 3; c++) if (m.f[0][c] != '#' || m.w[0][c] != ' ' || m.f[1][c] != '.') return false;
    for (int c = N - 6; DOOR == 2 && c < N; c++) if (m.f[0][c] != '#' || m.w[0][c] != ' ') return false;
    for (int l = 0; l < 2; l++) {                       // nothing in crumbs: every run of a kind is two cells or more
        int run = 1;
        for (int c = 1; c <= N; c++) { if (c < N && m.f[l][c] == m.f[l][c - 1]) { run++; continue; } if (run < 2) return false; run = 1; }
    }
    return up <= 3;
}
int main(int n, char** v) {
    if (string(v[1]) == "check") {
        DOOR = atoi(v[2]);
        Map m; getline(cin, m.f[1]); getline(cin, m.w[1]); getline(cin, m.f[0]); getline(cin, m.w[0]);
        cin >> m.k; int c, l; char x; while (cin >> c >> x >> l) m.h.push_back({c, l});
        for (auto* s : {&m.f[0], &m.f[1], &m.w[0], &m.w[1]}) s->resize(N, ' ');
        show(m, solve(m));
        return 0;
    }
    rng.seed(atoi(v[2])); int tries = atoi(v[3]), H = atoi(v[4]), K = atoi(v[5]), WALLS = atoi(v[6]); DOOR = atoi(v[7]); time_t end = time(0) + atoi(v[8]);
    Map best; double top = -1;
    for (int round = 0; round < 99 && time(0) < end; round++) {
        Map m; m.k = K;
        do {
            for (int l = 0; l < 2; l++) { m.f[l] = ""; m.w[l] = string(N, ' '); while ((int)m.f[l].size() < N) m.f[l] += string(2 + rnd(4), l ? "#s.."[rnd(4)] : "##ss."[rnd(5)]); m.f[l].resize(N); }
            if (rnd(2)) { m.f[0] = "###"; while ((int)m.f[0].size() < N) m.f[0] += string(3 + rnd(3), "s."[rnd(5) == 0]) + string(2 + rnd(2), '#'); m.f[0].resize(N); }
            for (int c = 0; c < 3; c++) m.f[0][c] = '#', m.f[1][c] = '.';
            for (int c = N - 6; c < N; c++) m.f[0][c] = '#';
            for (int k = 0; k < 2; k++) { int c = 3 + rnd(N - 6); if (m.f[0][c] == '#' && m.f[1][c] == '#') m.w[0][c] = '+'; }
            m.h.clear(); for (int i = 0; i < H - 1; i++) m.h.push_back({i < K ? 1 + rnd(10) : 3 + rnd(N - 7), rnd(2)});
            m.h.push_back({N - 2, 0}); if (DOOR == 2) m.h[H - 2] = {N - 5, 0};
        } while (!fit(m));
        double cur = -1; double heat = 1.5;
        for (int t = 0; t < tries && time(0) < end; t++, heat *= 1 - 3.0 / tries) {
            Map o = m;
            for (int e = 1 + rnd(3); e--;) switch (rnd(4)) {
                case 0: { int l = rnd(2), a = l ? 3 + rnd(N - 4) : 3 + rnd(N - 9); char k = "#s."[rnd(3)]; for (int c = a, w = 2 + rnd(3); w-- && c < (l ? N : N - 6); c++) o.f[l][c] = k; break; }
                case 1: { int i = rnd(H - DOOR); o.h[i] = {1 + rnd(N - 5), rnd(2)}; break; }
                case 2: { int c = 3 + rnd(N - 6); o.w[0][c] = o.w[0][c] == ' ' ? '+' : ' '; break; }
                case 3: { if (!WALLS) break; int l = rnd(2), c = 3 + rnd(N - 6); o.w[l][c] = o.w[l][c] == ' ' ? '|' : ' '; break; }
            }
            int walls = 0; for (int l = 0; l < 2; l++) walls += count(o.w[l].begin(), o.w[l].end(), '|');
            if (!fit(o) || walls > WALLS) continue;
            Res r = solve(o, false);
            double s = -9;
            if (r.len > 0) {
                set<int> used; for (auto& a : r.way) used.insert(a.first), used.insert(a.second);
                s = r.len + 0.4 * ((int)used.size() - H) + 0.01 * min(r.states, 60) - 3 * r.dead;
                if (WALLS) {                               // the walls must be what makes it long
                    Map b = o; b.w[1] = string(N, ' '); for (char& c : b.w[0]) if (c == '|') c = ' ';
                    int plain = solve(b, false).len;
                    if (plain > 0) s += min(3, r.len - plain) - 2;
                }
                if (s > top && !r.dead) { if (solve(o).stuck) s -= 2.5; else { top = s; best = o; } }
            }
            if (s >= cur || exp((s - cur) / heat) > rnd(1000) / 1000.0) { m = o; cur = s; }
        }
    }
    show(best, solve(best));
}
