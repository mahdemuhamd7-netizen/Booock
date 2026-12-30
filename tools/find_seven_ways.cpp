// Book 15: where the doors of a room stand. Each door leads into the same room as it tells it, and there other boards are.
// A door taken from anywhere leads into its telling; taken from inside its own telling, back into the room itself.
// A room is kept if every telling can be come to, from anywhere to anywhere (so nobody is shut in), by moves anyone can make.
// It is the harder the more doors one must go through to have seen them all.
// Usage: find_seven_ways SEED SECONDS DOORS MOST   |   find_seven_ways check < room
#include <bits/stdc++.h>
using namespace std;
const int R = 6, C = 12;
mt19937 rng; int rnd(int n) { return rng() % n; }
struct Room { int D; char b[8][R][C]; int dr[8], dc[8]; };        // tellings 1..D, 0 the room itself
struct To { int s; char m; };
bool on(const Room &g, int v, int r, int c) { return r == 0 || g.b[v][r][c] == '#'; }
int fall(const Room &g, int v, int r, int c) { while (!on(g, v, r, c)) r--; return r; }
int id(int v, int r, int c) { return (v * R + r) * C + c; }
void go(const Room &g, int st, bool wide, vector<To> &out) {
	out.clear(); int c = st % C, r = st / C % R, v = st / C / R;
	for (int d = -1; d < 2; d += 2) { int n = c + d; if (n < 0 || n >= C) continue;
		out.push_back({id(v, fall(g, v, r, n), n), d > 0 ? 'r' : 'l'});
		if (r + 1 < R && on(g, v, r + 1, n)) out.push_back({id(v, r + 1, n), d > 0 ? 'R' : 'L'}); }
	if (r + 1 < R && on(g, v, r + 1, c)) out.push_back({id(v, r + 1, c), 'u'});
	if (r > 0) out.push_back({id(v, fall(g, v, r - 1, c), c), 'd'});
	for (int d = 1; d <= g.D; d++) if (g.dr[d] == r && g.dc[d] == c) { int n = d == v ? 0 : d; out.push_back({id(n, fall(g, n, r, c), c), 'e'}); }
	if (!wide) return;
	bool seen[R][C][6] = {}; vector<array<int, 3>> q;
	auto add = [&](int r, int c, int b) { b = min(b, 5); if (r < 0 || r >= R || c < 0 || c >= C || seen[r][c][b]) return; seen[r][c][b] = true; q.push_back({r, c, b}); };
	add(r, c, 4); add(r + 1, c, 4);
	for (size_t i = 0; i < q.size(); i++) { auto [r, c, b] = q[i]; if (on(g, v, r, c)) out.push_back({id(v, r, c), 'x'}); if (b > 0) add(r, c - 1, b - 1), add(r, c + 1, b - 1); add(r - 1, c, b + 1); }
}
// fewest doors gone through to have been in every telling and be back; then the fewest moves. -1 if it cannot be
int tour(const Room &g, bool wide, string *way = nullptr) {
	int S = (g.D + 1) * R * C, F = (1 << g.D) - 1; vector<vector<To>> to(S); for (int s = 0; s < S; s++) go(g, s, wide, to[s]);
	vector<int> cost(S << g.D, INT_MAX), from(way ? S << g.D : 0, -1); string by(way ? S << g.D : 0, ' '); vector<vector<int>> q(1); cost[0] = 0; q[0].push_back(0);
	for (size_t k = 0; k < q.size(); k++) for (size_t i = 0; i < q[k].size(); i++) {
		int a = q[k][i], s = a >> g.D, m = a & F; if (cost[a] != (int)k) continue;
		if (m == F && s / C / R == 0 && s / C % R == 0) { if (way) { for (int x = a; from[x] >= 0; x = from[x]) *way += by[x]; reverse(way->begin(), way->end()); } return k; }
		for (auto &o : to[s]) { int v = o.s / C / R, n = o.s << g.D | (v ? m | 1 << (v - 1) : m), w = k + 1 + (o.m == 'e' ? 200 : 0); if (w < cost[n]) { cost[n] = w; if (way) from[n] = a, by[n] = o.m; if ((int)q.size() <= w) q.resize(w + 1); q[w].push_back(n); } }
	}
	return -1;
}
int shut(const Room &g) {                                              // places one can come to and not leave for the start
	int S = (g.D + 1) * R * C; vector<vector<int>> back(S); vector<char> in(S, 0), ok(S, 0); vector<int> q{0}; in[0] = 1; vector<To> o;
	for (size_t i = 0; i < q.size(); i++) { go(g, q[i], true, o); for (auto &t : o) if (!in[t.s]) in[t.s] = 1, q.push_back(t.s); }
	for (int s : q) { go(g, s, false, o); for (auto &t : o) back[t.s].push_back(s); }
	vector<int> p{0}; ok[0] = 1; for (size_t i = 0; i < p.size(); i++) for (int b : back[p[i]]) if (!ok[b]) ok[b] = 1, p.push_back(b);
	int n = 0; for (int s : q) n += !ok[s]; return n;
}
bool sound(const Room &g) {
	for (int d = 1; d <= g.D; d++) { if (g.dr[d] < 1) return false; for (int e = 1; e < d; e++) if (g.dr[d] == g.dr[e] ? abs(g.dc[d] - g.dc[e]) < 2 : g.dc[d] == g.dc[e] && abs(g.dr[d] - g.dr[e]) < 2) return false; } return true;
}
double worth(const Room &g, int most) {
	if (!sound(g)) return -1; string w; int a = tour(g, false, &w); if (a < 0) return 0; int b = tour(g, true); int s = shut(g);
	int boards = 0; for (int v = 0; v <= g.D; v++) for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) boards += g.b[v][r][c] == '#';
	return 1000 + 10.0 * min(b / 200, most) - 15.0 * max(0, a / 200 - most) - 30.0 * (a / 200 - b / 200) + 0.15 * min<int>(w.size(), 200) - 200.0 * (s > 0) - 0.12 * boards;
}
void print(const Room &g) {
	string w; int a = tour(g, false, &w); printf("# sure %d doors %d moves | wide %d | shut in %d\n# way %s\n", a / 200, (int)w.size(), tour(g, true) / 200, shut(g), w.c_str());
	for (int v = 0; v <= g.D; v++) { if (v) printf("door %d %d\n", g.dr[v], g.dc[v]); for (int r = R - 1; r; r--) { printf("row "); for (int c = 0; c < C; c++) putchar(g.b[v][r][c]); puts(""); } }
}
int main(int n, char **v) {
	Room g; memset(g.b, '.', sizeof g.b); g.D = 0;
	if (n > 1 && string(v[1]) == "check") { string k; int r = R - 1; while (cin >> k) { if (k == "door") { g.D++; cin >> g.dr[g.D] >> g.dc[g.D]; r = R - 1; } else if (k == "row") { cin >> k; for (int c = 0; c < C; c++) g.b[g.D][r][c] = k[c]; r--; } else getline(cin, k); } if (!sound(g)) puts("# not sound"); print(g); return 0; }
	rng.seed(atoi(v[1])); double secs = atof(v[2]); int D = atoi(v[3]), most = atoi(v[4]); auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	auto fresh = [&] { Room g; memset(g.b, '.', sizeof g.b); g.D = D; for (int v = 0; v <= D; v++) for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) if (rnd(10) < 3) g.b[v][r][c] = '#'; for (int d = 1; d <= D; d++) g.dr[d] = 1 + rnd(4), g.dc[d] = rnd(C); return g; };
	Room best = fresh(); double top = -9;
	while (gone() < secs) {
		Room a = fresh(); double s = worth(a, most); double t1 = gone(), len = secs / 4;
		while (gone() < min(secs, t1 + len)) {
			Room b = a; for (int k = 1 + rnd(3); k--;) { if (rnd(4) == 0) { int d = 1 + rnd(D); b.dr[d] = 1 + rnd(4); b.dc[d] = rnd(C); } else { char &x = b.b[rnd(D + 1)][1 + rnd(R - 1)][rnd(C)]; x = x == '#' ? '.' : '#'; } }
			double w = worth(b, most), T = 6.0 * (1 - (gone() - t1) / len) + 0.05; if (w >= s || exp((w - s) / T) * 1000 > rnd(1000)) a = b, s = w; if (s > top) top = s, best = a;
		}
	}
	print(best);
}
