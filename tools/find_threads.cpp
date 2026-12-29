// Book 17: rooms gone white, with traces of other worlds left in them. He touches one trace and then another of the same world, and
// a straight thread is drawn between them, with a plank hung on it at every column it passes: a way to walk. Threads may not cross, nor
// go through another trace, nor join what is joined already. A world is whole when all its traces hang together; the room when all are.
// Touching a first trace lets the whiteness on by a column from the left; the second, that ties the thread, does not. A world made
// whole drives it back two. Nothing under it is there, and he may not be.
// Kept: rooms with few ways to join everything, and where as many as can be of the things one may do lead nowhere.
// Usage: find_threads SEED SECONDS TRACES(e.g. 334)   |   find_threads check < room
#include <bits/stdc++.h>
using namespace std;
const int R = 5, C = 12, BACK = 2;
mt19937 rng; int rnd(int n) { return rng() % n; }
struct T { int r, c, w; }; struct Room { bool b[R][C]; vector<T> t; };
struct Edge { int a, b; };
struct Geo { vector<Edge> e; vector<vector<char>> x; int worlds; };
int turn(const T &a, const T &b, const T &c) { int k = (b.c - a.c) * (c.r - a.r) - (b.r - a.r) * (c.c - a.c); return (k > 0) - (k < 0); }
bool upon(const T &a, const T &b, const T &p) { return turn(a, b, p) == 0 && p.c >= min(a.c, b.c) && p.c <= max(a.c, b.c) && p.r >= min(a.r, b.r) && p.r <= max(a.r, b.r); }
Geo geo(const Room &g) {
	Geo o; o.worlds = 0; for (auto &t : g.t) o.worlds = max(o.worlds, t.w + 1); int n = g.t.size();
	for (int i = 0; i < n; i++) for (int j = i + 1; j < n; j++) if (g.t[i].w == g.t[j].w) { bool ok = true; for (int k = 0; k < n; k++) if (k != i && k != j && upon(g.t[i], g.t[j], g.t[k])) ok = false; if (ok) o.e.push_back({i, j}); }
	int m = o.e.size(); o.x.assign(m, vector<char>(m, 0));
	for (int i = 0; i < m; i++) for (int j = 0; j < m; j++) if (i != j) { auto [a, b] = o.e[i]; auto [c, d] = o.e[j]; if (a == c || a == d || b == c || b == d) continue; auto &t = g.t; o.x[i][j] = turn(t[a], t[b], t[c]) * turn(t[a], t[b], t[d]) < 0 && turn(t[c], t[d], t[a]) * turn(t[c], t[d], t[b]) < 0; }
	return o;
}
int root(const Room &g, const Geo &o, int set, int k) { static int p[32]; for (int i = 0; i < (int)g.t.size(); i++) p[i] = i; auto f = [&](int i) { while (p[i] != i) i = p[i]; return i; }; for (int e = 0; e < (int)o.e.size(); e++) if (set >> e & 1) p[f(o.e[e].a)] = f(o.e[e].b); return f(k); }
int apart(const Room &g, const Geo &o, int set, int w = -1) { int n = 0; for (int i = 0; i < (int)g.t.size(); i++) if (w < 0 || g.t[i].w == w) n++; for (int e = 0; e < (int)o.e.size(); e++) if ((set >> e & 1) && (w < 0 || g.t[o.e[e].a].w == w)) n--; return n - (w < 0 ? o.worlds : 1); }
int count(const Room &g, const Geo &o, int e, int set, int left) {      // the ways to join everything
	if (!left) return 1; if (e == (int)o.e.size()) return 0; int n = count(g, o, e + 1, set, left); for (int j = 0; j < e; j++) if ((set >> j & 1) && o.x[e][j]) return n; if (root(g, o, set, o.e[e].a) != root(g, o, set, o.e[e].b)) n += count(g, o, e + 1, set | 1 << e, left - 1); return n;
}
// heights are in units of a row over 27720, so that every plank's is whole
const int U = 27720; typedef array<vector<int>, C> Floors;
Floors floors(const Room &g, const Geo &o, int set) {
	Floors f; for (int c = 0; c < C; c++) { f[c].push_back(0); for (int r = 1; r < R; r++) if (g.b[r][c]) f[c].push_back(r * U); } for (auto &t : g.t) f[t.c].push_back(t.r * U);
	for (int e = 0; e < (int)o.e.size(); e++) if (set >> e & 1) { T a = g.t[o.e[e].a], b = g.t[o.e[e].b]; if (a.c > b.c) swap(a, b); for (int c = a.c + 1; c < b.c; c++) f[c].push_back(a.r * U + (b.r - a.r) * (c - a.c) * (U / (b.c - a.c))); }
	for (auto &v : f) sort(v.begin(), v.end()), v.erase(unique(v.begin(), v.end()), v.end()); return f;
}
struct P { int c, h; bool operator<(const P &o) const { return tie(c, h) < tie(o.c, o.h); } };
map<P, pair<P, char>> reach(const Floors &f, P from, int white) {
	map<P, pair<P, char>> in{{from, {from, '.'}}}; vector<P> q{from}; auto add = [&](P n, P p, char m) { if (n.c >= white && !in.count(n)) in[n] = {p, m}, q.push_back(n); };
	auto below = [&](int c, int h) { int b = 0; for (int x : f[c]) if (x <= h) b = x; return b; };
	auto above = [&](int c, int h) { int b = -1; for (int x : f[c]) if (x > h && x <= h + U) b = x; else if (x > h + U && x <= h + U * 5 / 4) return -1; return b; };
	for (size_t i = 0; i < q.size(); i++) { P p = q[i]; for (int d = -1; d < 2; d += 2) if (p.c + d >= 0 && p.c + d < C) { add({p.c + d, below(p.c + d, p.h)}, p, d > 0 ? 'r' : 'l'); int a = above(p.c + d, p.h); if (a >= p.h + U / 4) add({p.c + d, a}, p, d > 0 ? 'R' : 'L'); }
		int a = above(p.c, p.h); if (a > 0) add({p.c, a}, p, 'u'); if (p.h > 0) add({p.c, below(p.c, p.h - 1)}, p, 'd'); }
	return in;
}
string path(map<P, pair<P, char>> &in, P to) { string s; while (in[to].second != '.') s += in[to].second, to = in[to].first; reverse(s.begin(), s.end()); return s; }
struct Seen { bool wins; string way; };
struct Look { const Room &g; Geo o; map<array<int, 3>, Seen> seen; size_t cap; bool words; };
bool wins(Look &l, int set, int white, int at) {
	if (!apart(l.g, l.o, set)) return true; array<int, 3> k{set, white, at}; auto it = l.seen.find(k); if (it != l.seen.end()) return it->second.wins; if (l.seen.size() >= l.cap) return false; l.seen[k] = {false, ""};
	auto f = floors(l.g, l.o, set); P p = at < 0 ? P{0, 0} : P{l.g.t[at].c, l.g.t[at].r * U}; auto in = reach(f, p, white); bool any = false; string best;
	for (int a = 0; a < (int)l.g.t.size(); a++) { P pa{l.g.t[a].c, l.g.t[a].r * U}; if (!in.count(pa) || pa.c < white + 1) continue; auto to = reach(f, pa, white + 1);
		for (int e = 0; e < (int)l.o.e.size(); e++) { if (set >> e & 1 || (l.o.e[e].a != a && l.o.e[e].b != a)) continue; int b = l.o.e[e].a ^ l.o.e[e].b ^ a; P pb{l.g.t[b].c, l.g.t[b].r * U}; if (!to.count(pb)) continue; bool cut = false; for (int j = 0; j < (int)l.o.e.size(); j++) cut |= (set >> j & 1) && l.o.x[e][j]; if (cut || root(l.g, l.o, set, a) == root(l.g, l.o, set, b)) continue;
			int s = set | 1 << e, w = white + 1; if (!apart(l.g, l.o, s, l.g.t[a].w)) w = max(0, w - BACK); if (wins(l, s, w, b) && !any) { any = true; if (l.words) best = path(in, pa) + "e" + path(to, pb) + "e" + l.seen[{s, w, b}].way; } } }
	l.seen[k] = {any, best}; return any;
}
bool sound(const Room &g) {
	for (int i = 0; i < (int)g.t.size(); i++) { if (g.t[i].c < 1) return false; for (int j = 0; j < i; j++) if (g.t[i].c == g.t[j].c && abs(g.t[i].r - g.t[j].r) < 1) return false; } return true;
}
double worth(const Room &g) {
	if (!sound(g)) return -1; Look l{g, geo(g), {}, 6000, false}; int S = count(g, l.o, 0, 0, apart(g, l.o, 0)); if (!S) return 0; if (!wins(l, 0, 0, -1)) return 1 + 1.0 / S;
	int dead = 0; for (auto &x : l.seen) dead += !x.second.wins; int n = 0; for (auto &r : g.b) for (bool x : r) n += x; return 10 + 100.0 * dead / l.seen.size() + 25.0 / S + 4 * log(l.seen.size()) - 0.15 * n;
}
void print(const Room &g) {
	Look l{g, geo(g), {}, 2000000, true}; int S = count(g, l.o, 0, 0, apart(g, l.o, 0)); bool ok = wins(l, 0, 0, -1); int dead = 0; for (auto &x : l.seen) dead += !x.second.wins;
	printf("# threads %d | ways to join all %d | states %d, dead %d%% | %s\n# way %s\n", apart(g, l.o, 0), S, (int)l.seen.size(), int(100.0 * dead / l.seen.size()), ok ? "can be done" : "CANNOT", l.seen[{0, 0, -1}].way.c_str());
	for (int r = R - 1; r; r--) { printf("row "); for (int c = 0; c < C; c++) putchar(g.b[r][c] ? '#' : '.'); puts(""); } for (auto &t : g.t) printf("trace %d %d %d\n", t.w, t.r, t.c);
}
int main(int n, char **v) {
	Room g; memset(g.b, 0, sizeof g.b);
	if (string(v[1]) == "check") { string l; int r = R - 1; while (getline(cin, l)) { stringstream s(l); string k; s >> k; if (k == "row") { s >> k; for (int c = 0; c < C; c++) g.b[r][c] = k[c] == '#'; r--; } else if (k == "trace") { T t; s >> t.w >> t.r >> t.c; g.t.push_back(t); } } if (!sound(g)) puts("# not sound"); print(g); return 0; }
	rng.seed(atoi(v[1])); double secs = atof(v[2]); string k = v[3]; auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	auto fresh = [&] { Room g; memset(g.b, 0, sizeof g.b); for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) g.b[r][c] = rnd(10) < 3; for (int w = 0; w < (int)k.size(); w++) for (int i = 0; i < k[w] - '0'; i++) g.t.push_back({rnd(R), 1 + rnd(C - 1), w}); return g; };
	Room best = fresh(); double top = -9;
	while (gone() < secs) {
		Room a = fresh(); double s = worth(a), t1 = gone(), len = secs / 4;
		while (gone() < min(secs, t1 + len)) {
			Room b = a; for (int q = 1 + rnd(2); q--;) { if (rnd(3)) { auto &t = b.t[rnd(b.t.size())]; if (rnd(2)) t.r = rnd(R), t.c = 1 + rnd(C - 1); else { t.r = max(0, min(R - 1, t.r + rnd(3) - 1)); t.c = max(1, min(C - 1, t.c + rnd(3) - 1)); } } else { bool &x = b.b[1 + rnd(R - 1)][rnd(C)]; x = !x; } }
			double w = worth(b), T = 6.0 * (1 - (gone() - t1) / len) + 0.05; if (w >= s || exp((w - s) / T) * 1000 > rnd(1000)) a = b, s = w; if (s > top) top = s, best = a;
		}
	}
	print(best);
}
