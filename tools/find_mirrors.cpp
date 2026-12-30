// Finds the board of the lighthouse's side room (book 5). g++ -O2 -o /tmp/fm tools/find_mirrors.cpp && /tmp/fm SEED SECONDS
// A beam comes in at the left of row IN. A mirror is / or \, and only one the beam reaches can be turned; the
// one the beam came to next turns with it. '#' stops the beam; it must go out at the right of row
// OUT. Counted: the shortest answer, how many of its turns go back to a mirror already turned, and that no board
// it can come to is a dead end. Printed: the board, and the answer by cells.
#include <bits/stdc++.h>
using namespace std;
const int W = 9, H = 5;
struct Board { string g; int in, out; };
bool trace(const Board& b, const vector<int>& id, int s, vector<int>& hit) {
    int x = 0, y = b.in, dx = 1, dy = 0; hit.clear();
    for (int k = 0; k < 400; k++) {
        if (x == W && y == b.out) return true;
        if (x < 0 || y < 0 || x >= W || y >= H) return false;
        int c = y * W + x;
        if (b.g[c] == '#') return false;
        if (id[c] >= 0) {
            hit.push_back(id[c]);
            bool slash = (b.g[c] == '/') != (s >> id[c] & 1);
            int t = dx; dx = slash ? -dy : dy; dy = slash ? -t : t;
        }
        x += dx; y += dy;
    }
    return false;
}
struct Res { int len = -1, again = 0, fair = 0; vector<int> way; };
Res solve(const Board& b) {
    vector<int> id(W * H, -1), cell; for (int c = 0; c < W * H; c++) if (b.g[c] == '/' || b.g[c] == '\\') id[c] = cell.size(), cell.push_back(c);
    int M = cell.size();
    vector<int> d(1 << M, -1), from(d.size()), by(d.size()), q{0}, goals, hit; vector<vector<int>> back(1 << M); d[0] = 0; Res r;
    for (size_t i = 0; i < q.size(); i++) {
        int s = q[i];
        if (trace(b, id, s, hit)) { goals.push_back(s); continue; }
        for (size_t k = 0; k < hit.size(); k++) { int m = hit[k], n = s ^ 1 << m; if (k + 1 < hit.size() && hit[k + 1] != m) n ^= 1 << hit[k + 1]; back[n].push_back(s); if (d[n] < 0) d[n] = d[s] + 1, from[n] = s, by[n] = m, q.push_back(n); }
    }
    if (goals.empty()) return r;
    r.len = d[goals[0]]; set<int> seen;
    for (int t = goals[0]; t; t = from[t]) { r.way.insert(r.way.begin(), cell[by[t]]); if (!seen.insert(by[t]).second) r.again++; }
    vector<char> ok(1 << M, 0); vector<int> st = goals; size_t n = goals.size(); for (int g : goals) ok[g] = 1;
    while (st.size()) { int s = st.back(); st.pop_back(); for (int p : back[s]) if (!ok[p]) ok[p] = 1, n++, st.push_back(p); }
    r.fair = n == q.size();
    return r;
}
int main(int, char** v) {
    mt19937 r(atoi(v[1])); time_t end = time(0) + atoi(v[2]); Board best; double top = -9;
    auto count = [](const Board& b) { return std::count(b.g.begin(), b.g.end(), '/') + std::count(b.g.begin(), b.g.end(), '\\'); };
    auto score = [](const Res& s) { return s.len < 0 ? -9.0 : s.len + 1.5 * s.again - 6 * !s.fair; };
    while (time(0) < end) {
        Board b; b.in = r() % H; b.out = r() % H; b.g = string(W * H, '.'); for (int k = 0; k < 11; k++) b.g[r() % (W * H)] = "/\\"[r() % 2];
        double cur = score(solve(b)), heat = 2;
        for (int t = 0; t < 6000 && time(0) < end; t++, heat *= 0.9994) {
            Board o = b;
            for (int e = 1 + r() % 2; e--;) o.g[r() % (W * H)] = "...//\\\\##"[r() % 9];
            if (count(o) > 11) continue;
            if (r() % 12 == 0) o.out = r() % H;
            double s = score(solve(o));
            if (s >= cur || exp((s - cur) / heat) > r() % 1000 / 1000.0) b = o, cur = s;
            if (s > top) top = s, best = o;
        }
    }
    Res z = solve(best);
    for (int y = 0; y < H; y++) puts(best.g.substr(y * W, W).c_str());
    printf("in %d out %d turns %d again %d fair %d :", best.in, best.out, z.len, z.again, z.fair); for (int c : z.way) printf(" %d", c); puts("");
}
