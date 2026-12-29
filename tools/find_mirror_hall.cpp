// Finds and checks the halls of book 6 (docs/BOOK6_BLACK_MIRRORS.md).
//   g++ -O3 -march=native -std=c++17 -o /tmp/mh tools/find_mirror_hall.cpp
//   mh find SEED SECONDS LEVELS STANDS FLAT MIRRORS(a letter each: m, b) SHARDS WALLS      mh check < map
// A hall is N cells wide. Map: from the top storey down, a row of floor (# there, . not) and a row of what stands on
// it (| a wall, + steps to the storey above). Then
//   stand CxL...    where a mirror can stand; a ~ after it: laid flat
//   mirror SM...    the mirrors: the stand, < or > or ~ the way it looks, m or b
//   shard CxL...
// A mirror of kind m, looking left from cell s, makes cells s+1..s+K of its storey the reflection of s-1..s-K: floor,
// walls, steps and shards. Laid flat it makes s-3..s+3 what the storey above has there. Kind b shows nothing: what is
// behind it is not there at all. Only what is real is reflected. Where two mirrors reach one cell, what either shows is
// there. The first and last two cells, and any cell with a stand, never change. He carries one mirror.
// check prints: dead (states with no way on), stuck (states the end cannot be reached from), then the shortest answer:
// -S take, +S< +S> +S~ set down looking that way, cCxL a shard taken standing there.
#include <bits/stdc++.h>
using namespace std;
const int N = 30, K = 6, FLAT = 3, ML = 4;
int WIDE = 0;
struct Cell { int8_t c, l; };
struct Mirror { int8_t stand, way; char kind; };          // way 0 looks left, 1 looks right, 2 flat
struct Hall { int L; bool fl[ML][N], wa[ML][N], st[ML][N]; vector<Cell> stands; vector<int> flat; vector<Mirror> mir; vector<Cell> shards; };
struct Now { bool fl[ML][N], wa[ML][N], st[ML][N]; vector<vector<int>> at; };      // at: the cells each shard can be taken in

// where[i] = stand*4+way, or -1 in his hand
void show(const Hall& h, const vector<int>& where, int got, Now& o) {
    static thread_local bool cover[ML][N], fixed_[ML][N];
    memset(cover, 0, sizeof cover); memset(fixed_, 0, sizeof fixed_);
    for (auto s : h.stands) fixed_[s.l][s.c] = 1;
    for (int l = 0; l < h.L; l++) for (int c : {0, 1, N - 2, N - 1}) fixed_[l][c] = 1;
    memcpy(o.fl, h.fl, sizeof o.fl); memcpy(o.wa, h.wa, sizeof o.wa); memcpy(o.st, h.st, sizeof o.st);
    o.at.assign(h.shards.size(), {});
    auto each = [&](auto f) {
        for (size_t i = 0; i < h.mir.size(); i++) if (where[i] >= 0) {
            Cell s = h.stands[where[i] >> 2]; int w = where[i] & 3;
            if (w == 2) for (int c = s.c - FLAT; c <= s.c + FLAT; c++) f(i, s.l, c, s.l + 1, c);
            else for (int d = 1; d <= K; d++) { int k = w == 0 ? 1 : -1; f(i, s.l, s.c + k * d, s.l, s.c - k * d); }
        } };
    each([&](int, int l, int c, int, int) { if (c >= 0 && c < N && !fixed_[l][c] && !cover[l][c]) cover[l][c] = 1, o.fl[l][c] = o.wa[l][c] = o.st[l][c] = 0; });
    for (size_t k = 0; k < h.shards.size(); k++) if (!(got >> k & 1) && !cover[h.shards[k].l][h.shards[k].c]) o.at[k].push_back(h.shards[k].l * N + h.shards[k].c);
    each([&](int i, int l, int c, int fl, int fc) {
        if (h.mir[i].kind == 'b' || c < 0 || c >= N || fixed_[l][c] || fc < 0 || fc >= N || fl >= h.L) return;
        o.fl[l][c] |= h.fl[fl][fc]; o.wa[l][c] |= h.wa[fl][fc]; o.st[l][c] |= h.st[fl][fc];
        for (size_t k = 0; k < h.shards.size(); k++) if (!(got >> k & 1) && h.shards[k].l == fl && h.shards[k].c == fc) o.at[k].push_back(l * N + c); });
    for (int l = 0; l + 1 < h.L; l++) for (int c = 0; c < N; c++) if (o.wa[l][c]) o.fl[l + 1][c] = 1;       // the top of a wall can be stood on
}
void flood(const Hall& h, const Now& o, int from, bitset<ML * N>& seen) {
    seen.reset(); static thread_local vector<int> q; q.assign(1, from); seen[from] = 1;
    auto go = [&](int l, int c) { if (c >= 0 && c < N && o.fl[l][c] && !o.wa[l][c] && !seen[l * N + c]) seen[l * N + c] = 1, q.push_back(l * N + c); };
    for (size_t i = 0; i < q.size(); i++) {
        int l = q[i] / N, c = q[i] % N;
        auto fall = [&](int c2) { if (c2 < 0 || c2 >= N) return; for (int d = l - 1; d >= 0; d--) if (o.fl[d][c2]) { go(d, c2); return; } };
        if (l && !o.wa[l - 1][c]) fall(c);                      // down through the boards
        for (int s : {-1, 1}) for (int k = 1; k <= (WIDE ? 5 : 3); k++) {
            int c2 = c + s * k; if (c2 < 0 || c2 >= N || o.wa[l][c2]) break;
            if (k <= 3 || (WIDE && o.st[l][c])) go(l, c2);
            if (l && !o.fl[l][c2]) fall(c2);
        }
        if (o.st[l][c] && l + 1 < h.L && (WIDE || !o.wa[l + 1][c])) for (int s : {-1, 1}) for (int k = 0; k <= (WIDE ? 3 : 1); k++) {
            int c2 = c + s * k; if (c2 < 0 || c2 >= N || o.wa[l + 1][c2]) break;
            go(l + 1, c2);
        }
    }
}
struct Res { int len = -1, dead = 0, stuck = 0, states = 0, asked = 0; string way; };
Res solve(const Hall& h, bool full, size_t cap = 60000) {
    Res r; int M = h.mir.size(), all = (1 << h.shards.size()) - 1;
    struct S { vector<int> w; int got, at; };
    auto key = [&](const S& s) { uint64_t k = s.at * 16 + s.got; for (int x : s.w) k = k * 65 + x + 1; return k; };
    unordered_map<uint64_t, int> id; vector<S> v; vector<int> d, from; vector<string> act; vector<vector<int>> back; vector<int> ends;
    S a; for (auto& m : h.mir) a.w.push_back(m.stand * 4 + m.way); a.got = 0; a.at = 0;
    auto add = [&](const S& s, int p, string t) { auto [it, fresh] = id.emplace(key(s), v.size()); if (fresh) v.push_back(s), d.push_back(p < 0 ? 0 : d[p] + 1), from.push_back(p), act.push_back(t), back.emplace_back(); if (p >= 0) back[it->second].push_back(p); };
    add(a, -1, ""); Now o; bitset<ML * N> seen;
    for (size_t i = 0; i < v.size(); i++) {
        if (v.size() > cap) { r.len = -2; return r; }
        S s = v[i];
        if (s.got == all) { if (r.len < 0) { r.len = d[i]; for (int t = i; t > 0; t = from[t]) r.way = " " + act[t] + r.way; if (!full) return r; } ends.push_back(i); continue; }
        show(h, s.w, s.got, o); flood(h, o, s.at, seen);
        int hand = -1; for (int m = 0; m < M; m++) if (s.w[m] < 0) hand = m;
        int n0 = v.size(), acts = 0;
        for (size_t k = 0; k < h.stands.size(); k++) {
            int p = h.stands[k].l * N + h.stands[k].c; if (!seen[p]) continue;
            int on = -1; for (int m = 0; m < M; m++) if (s.w[m] >= 0 && s.w[m] >> 2 == (int)k) on = m;
            S t = s; t.at = p;
            if (hand < 0 && on >= 0) { t.w[on] = -1; add(t, i, "-" + to_string(k)); acts++; }
            if (hand >= 0 && on < 0) for (int w = h.flat[k] ? 2 : 0; w <= (h.flat[k] ? 2 : 1); w++) { t.w[hand] = k * 4 + w; add(t, i, "+" + to_string(k) + "<>~"[w]); acts++; }
        }
        for (size_t k = 0; k < h.shards.size(); k++) for (int p : o.at[k]) if (seen[p]) { S t = s; t.got |= 1 << k; t.at = p; add(t, i, "c" + to_string(p % N) + "x" + to_string(p / N)); acts++; }
        if (!acts) r.dead++; (void)n0;
    }
    r.states = v.size();
    vector<char> ok(v.size(), 0); vector<int> st = ends; for (int e : ends) ok[e] = 1;
    while (st.size()) { int s = st.back(); st.pop_back(); for (int p : back[s]) if (!ok[p]) ok[p] = 1, st.push_back(p); }
    for (char c : ok) r.stuck += !c;
    return r;
}
void print(const Hall& h) {
    for (int l = h.L - 1; l >= 0; l--) { for (int c = 0; c < N; c++) putchar(h.fl[l][c] ? '#' : '.'); puts(""); string s; for (int c = 0; c < N; c++) s += h.wa[l][c] ? '|' : h.st[l][c] ? '+' : ' '; while (s.size() && s.back() == ' ') s.pop_back(); puts(s.c_str()); }
    printf("stand"); for (size_t i = 0; i < h.stands.size(); i++) printf(" %dx%d%s", h.stands[i].c, h.stands[i].l, h.flat[i] ? "~" : "");
    printf("\nmirror"); for (auto& m : h.mir) printf(" %d%c%c", m.stand, "<>~"[m.way], m.kind);
    printf("\nshard"); for (auto s : h.shards) printf(" %dx%d", s.c, s.l); puts("");
}
bool tidy(Hall& h) {                       // what every hall must be
    for (int l = 0; l < h.L; l++) for (int c = 0; c < N; c++) {
        if (c < 2 || c > N - 3) { h.wa[l][c] = h.st[l][c] = 0; h.fl[l][c] = l == 0; }
        if (l == h.L - 1) h.st[l][c] = 0;
        if (h.wa[l][c]) h.st[l][c] = 0, h.fl[l][c] = 1;
        if (h.st[l][c]) h.fl[l][c] = 1;
    }
    for (int l = 0; l + 1 < h.L; l++) for (int c = 0; c < N; c++) if (h.st[l][c] || h.wa[l][c]) h.fl[l + 1][c] = 1;
    vector<Cell> all = h.stands; all.insert(all.end(), h.shards.begin(), h.shards.end());
    for (size_t i = 0; i < all.size(); i++) { auto s = all[i]; if (s.c < 2 || s.c > N - 3 || h.st[s.l][s.c] || h.wa[s.l][s.c]) return false; h.fl[s.l][s.c] = 1; if (h.wa[s.l][s.c]) return false; if (s.l && h.wa[s.l - 1][s.c]) return false;
        for (size_t j = 0; j < i; j++) if (all[j].l == s.l && abs(all[j].c - s.c) < 2) return false; }
    for (int l = 0; l < h.L; l++) for (int c = 2; c < N - 2; c++) {   // no crumbs of floor in the galleries
        if (l && h.fl[l][c] && !h.fl[l][c - 1] && !h.fl[l][c + 1] && !(h.wa[l - 1][c])) return false;
    }
    return true;
}
int main(int n, char** v) {
    if (!strcmp(v[1], "check")) {
        Hall h{}; vector<string> rows; string s; while (getline(cin, s)) rows.push_back(s);
        size_t i = 0; while (rows[i].compare(0, 5, "stand")) i++;
        h.L = i / 2; for (int l = 0; l < h.L; l++) for (int c = 0; c < N; c++) { auto at = [&](string& t) { return c < (int)t.size() ? t[c] : ' '; }; string &f = rows[(h.L - 1 - l) * 2], &g = rows[(h.L - 1 - l) * 2 + 1]; h.fl[l][c] = at(f) == '#'; h.wa[l][c] = at(g) == '|'; h.st[l][c] = at(g) == '+'; }
        for (; i < rows.size(); i++) { stringstream t(rows[i]); string w, x; t >> w; while (t >> x) { int c, l; if (w == "mirror") { h.mir.push_back({(int8_t)atoi(x.c_str()), (int8_t)string("<>~").find(x[x.size() - 2]), x.back()}); continue; } sscanf(x.c_str(), "%dx%d", &c, &l); if (w == "stand") h.stands.push_back({(int8_t)c, (int8_t)l}), h.flat.push_back(x.back() == '~'); else h.shards.push_back({(int8_t)c, (int8_t)l}); } }
        for (WIDE = 0; WIDE < 2; WIDE++) { Res r = solve(h, true, 5000000); printf("# %s len %d dead %d stuck %d states %d :%s\n", WIDE ? "wide" : "    ", r.len, r.dead, r.stuck, r.states, r.way.c_str()); }
        return 0;
    }
    mt19937 r(atoi(v[2])); time_t end = time(0) + atoi(v[3]); int L = atoi(v[4]), ST = atoi(v[5]), FL = atoi(v[6]), SH = atoi(v[8]), WA = atoi(v[9]); string MI = v[7];
    double top = -1; Hall best{};
    auto score = [&](Hall& h) { double b = 1e9; for (WIDE = 0; WIDE < 2; WIDE++) { Res s = solve(h, true, h.L > 2 ? 25000 : 9000); double x = s.len < 0 ? -1 : s.len - (s.stuck ? 3 + 6.0 * s.stuck / s.states : 0); b = min(b, x); if (b < 0) break; } return b; };
    auto cell = [&](int lv) { return Cell{(int8_t)(2 + r() % (N - 4)), (int8_t)lv}; };
    while (time(0) < end) {
        Hall h{}; h.L = L;
        for (int l = 0; l < L; l++) { bool on = 1; for (int c = 0; c < N; c++) { if (r() % 4 == 0) on = !on; h.fl[l][c] = on; } }
        for (int w = 0; w < WA; w++) h.wa[r() % L][2 + r() % (N - 4)] = 1;
        for (int l = 0; l + 1 < L; l++) for (int k = 0; k < 2; k++) h.st[l][2 + r() % (N - 4)] = 1;
        for (int k = 0; k < ST; k++) h.stands.push_back(cell(k < FL ? r() % max(1, L - 1) : r() % L)), h.flat.push_back(k < FL);
        for (size_t k = 0; k < MI.size(); k++) { int s = k + (FL && ST - FL >= (int)MI.size() ? FL : 0); h.mir.push_back({(int8_t)s, (int8_t)(h.flat[s] ? 2 : r() % 2), MI[k]}); }
        for (int k = 0; k < SH; k++) h.shards.push_back(cell(r() % L));
        if (!tidy(h)) continue;
        double cur = score(h), heat = 1.5; if (cur < 0 && r() % 20) continue;
        for (int t = 0; t < 5000 && time(0) < end; t++, heat *= 0.9992) {
            Hall o = h;
            for (int e = 1 + r() % 3; e--;) switch (r() % 7) {
                case 0: case 1: { int l = r() % L, c = r() % N, k = 1 + r() % 3; bool b = r() % 2; while (k-- && c < N) o.fl[l][c++] = b; break; }
                case 2: { int l = r() % L, c = r() % N; if (o.wa[l][c]) o.wa[l][c] = 0; else { int k = 0; for (int a = 0; a < L; a++) for (int b = 0; b < N; b++) k += o.wa[a][b]; if (k < WA) o.wa[l][c] = 1; } break; }
                case 3: { if (L < 2) break; int l = r() % (L - 1), c = r() % N; int k = 0; for (int b = 0; b < N; b++) k += o.st[l][b]; if (o.st[l][c]) o.st[l][c] = 0; else if (k < 3) o.st[l][c] = 1; break; }
                case 4: case 5: { int k = r() % o.stands.size(); if (r() % 2) o.stands[k].c += r() % 5 - 2; else o.stands[k] = cell(o.flat[k] ? r() % (L - 1) : r() % L); break; }
                case 6: { int k = r() % o.shards.size(); if (r() % 2) o.shards[k].c += r() % 5 - 2; else o.shards[k] = cell(r() % L); break; }
            }
            if (!tidy(o)) continue;
            double s = score(o);
            if (s >= cur || exp((s - cur) / heat) > r() % 1000 / 1000.0) { h = o; cur = s; }
            if (s > top) top = s, best = o;
        }
    }
    print(best); for (WIDE = 0; WIDE < 2; WIDE++) { Res s = solve(best, true, 5000000); printf("# %s len %d dead %d stuck %d states %d :%s\n", WIDE ? "wide" : "    ", s.len, s.dead, s.stuck, s.states, s.way.c_str()); }
}
