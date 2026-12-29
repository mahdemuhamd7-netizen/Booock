// Finds the secret room of book 6. g++ -O3 -std=c++17 -o /tmp/tw tools/find_twin_way.cpp && /tmp/tw SEED SECONDS
// He walks above the glass, his reflection below it the other way: every step he takes right it takes left, unless
// something stops it. If he is stopped, so is it. Each of his gates is open while it stands on that gate's plate; each
// of its gates while he stands on that one's. Both must stand on their stones at once. Places are half cells, 0..M.
// Kept: the layout whose easiest answer turns back the most times, from no state of which the end is out of reach.
#include <bits/stdc++.h>
using namespace std;
const int M = 28, G = 3;
struct Way { int gate[2][G], plate[2][G], stone[2], from[2]; };      // [0] his, [1] its; plate[i][k] opens gate[1-i][k]
bool step(const Way& w, int& a, int& b, int d) {
    auto shut = [&](int who, int at, int other) { for (int k = 0; k < G; k++) if (w.gate[who][k] == at && abs(other - w.plate[1 - who][k]) > 1) return true; return at < 0 || at > M; };
    if (shut(0, a + d, b)) return false;
    bool stay = shut(1, b - d, a); a += d; if (!stay) b -= d; return true;
}
int solve(const Way& w, string* way = 0, bool* fair = 0) {           // turns; way: where he turns back
    auto id = [](int a, int b, int d) { return (a * (M + 1) + b) * 2 + d; }; const int Z = (M + 1) * (M + 1) * 2;
    vector<int> dist(Z, 1e9), from(Z, -1); deque<int> q; for (int d : {0, 1}) dist[id(w.from[0], w.from[1], d)] = 0, q.push_back(id(w.from[0], w.from[1], d));
    vector<vector<int>> back(Z); int best = -1; vector<int> ends, all;
    vector<char> done(Z, 0);
    while (q.size()) {
        int s = q.front(); q.pop_front(); if (done[s]) continue; done[s] = 1; all.push_back(s);
        int d = s & 1, a = s / 2 / (M + 1), b = s / 2 % (M + 1);
        if (a == w.stone[0] && b == w.stone[1]) { if (best < 0) best = s; ends.push_back(s); continue; }
        int t = s ^ 1; back[t].push_back(s); if (dist[t] > dist[s] + 1) dist[t] = dist[s] + 1, from[t] = s, q.push_back(t);
        int a2 = a, b2 = b; if (step(w, a2, b2, d ? 1 : -1)) { t = id(a2, b2, d); back[t].push_back(s); if (dist[t] > dist[s]) dist[t] = dist[s], from[t] = s, q.push_front(t); }
    }
    if (best < 0) return -1;
    if (fair) { vector<char> ok(Z, 0); size_t n = ends.size(); vector<int> st = ends; for (int e : ends) ok[e] = 1; while (st.size()) { int s = st.back(); st.pop_back(); for (int p : back[s]) if (done[p] && !ok[p]) ok[p] = 1, n++, st.push_back(p); } *fair = n == all.size(); }
    if (way) { vector<int> p; for (int s = best; s >= 0; s = from[s]) p.push_back(s); reverse(p.begin(), p.end()); for (size_t i = 1; i < p.size(); i++) if ((p[i] ^ p[i - 1]) == 1) *way += to_string(p[i] / 2 / (M + 1)) + " "; *way += to_string(w.stone[0]); }
    return dist[best];
}
int main(int, char** v) {
    mt19937 r(atoi(v[1])); time_t end = time(0) + atoi(v[2]); Way best{}; int top = -1;
    auto good = [](const Way& w) { for (int i : {0, 1}) { vector<int> all{w.stone[i], w.from[i]}; for (int k = 0; k < G; k++) all.push_back(w.gate[i][k]), all.push_back(w.plate[i][k]); sort(all.begin(), all.end()); for (size_t k = 1; k < all.size(); k++) if (all[k] - all[k - 1] < 2) return false; } return w.from[0] == 0; };
    while (time(0) < end) {
        Way w; do { for (int i : {0, 1}) { w.stone[i] = r() % (M + 1); w.from[i] = r() % (M + 1); for (int k = 0; k < G; k++) w.gate[i][k] = 1 + r() % (M - 1), w.plate[i][k] = r() % (M + 1); } w.from[0] = 0; } while (!good(w));
        auto score = [&](const Way& x) { bool f = true; int s = solve(x, 0, &f); return f ? s : min(s, 1); };
        int cur = score(w); double heat = 2;
        for (int t = 0; t < 4000 && time(0) < end; t++, heat *= 0.999) {
            Way o = w; int i = r() % 2, k = r() % G; switch (r() % 4) { case 0: o.gate[i][k] = 1 + r() % (M - 1); break; case 1: o.plate[i][k] = r() % (M + 1); break; case 2: o.stone[i] = r() % (M + 1); break; default: o.from[1] = r() % (M + 1); }
            if (!good(o)) continue; int s = score(o); if (s >= cur || exp((s - cur) / heat) > r() % 1000 / 1000.0) w = o, cur = s; if (s > top) top = s, best = o;
        }
    }
    string way; solve(best, &way); printf("turns %d\n", top);
    for (int i : {0, 1}) { printf("%s from %d stone %d gates", i ? "its" : "his", best.from[i], best.stone[i]); for (int g : best.gate[i]) printf(" %d", g); printf(" plates"); for (int g : best.plate[i]) printf(" %d", g); puts(""); }
    printf("he turns back at %s\n", way.c_str());
}
