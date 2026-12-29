// Book 18: a room of ledges and a few beds of earth. A seed planted in a bed gives the whole room a law of an earlier book, and the
// laws work on the ledges one after another in the order they were planted. A seed taken up again takes its law with it.
// 0 mirrors: left for right.  1 the turned sea: top for bottom.  2 the shadow: every ledge has another at its right.
// 3 the letter: the right half folds over on the left.  4 the machines: all goes on by three columns, round.  5 the garden: every ledge
// has another over it.  6 yesterday: the ledges are there too as they were before the last law.  7 the sleeping city: all sinks a storey.
// Beds and buds have their own ledge, which no law moves. A bud opens only with
// the moon on it: no ledge anywhere over it. Buds shut again whenever a seed is planted or taken up, so all are to be touched under one
// order of laws. Kept: rooms that few orders open, and that take the most planting to come to. BASE: laws already on the room, which
// cannot be taken up nor planted again (the Keeper's).
// SPARE=1 allows rooms the skilled can open without the newest seed, though not with fewer.
// Usage: find_seeds SEED SECONDS SEEDS BEDS BUDS MOST [BASE]   |   find_seeds check < room
#include <bits/stdc++.h>
using namespace std;
typedef unsigned long long U; const int R = 5, C = 12; const U ALL = ((1ull << (R * C)) - 1) & ~((1ull << C) - 1);
mt19937 rng; int rnd(int n) { return rng() % n; } int bit(int r, int c) { return r * C + c; }
struct Room { U m = 0; vector<int> beds, buds; string base, seeds; int leaks = 0; };      // laws as '0'..'7'
U law(int k, U m, U before) {
	U o = 0; auto each = [&](auto f) { for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) if (m >> bit(r, c) & 1) f(r, c); };
	switch (k) { case 0: each([&](int r, int c) { o |= 1ull << bit(r, C - 1 - c); }); break; case 1: each([&](int r, int c) { o |= 1ull << bit(R - r, c); }); break;
		case 2: o = m; each([&](int r, int c) { if (c + 1 < C) o |= 1ull << bit(r, c + 1); }); break; case 3: each([&](int r, int c) { o |= 1ull << bit(r, min(c, C - 1 - c)); }); break;
		case 4: each([&](int r, int c) { o |= 1ull << bit(r, (c + 3) % C); }); break; case 5: o = (m | m << C) & ALL; break; case 6: o = m | before; break; case 7: o = (m >> C) & ALL; break; }
	return o;
}
U told(const Room &g, const string &laws) { U m = g.m, was = g.m; for (char k : g.base + laws) { U n = law(k - '0', m, was); was = m; m = n; } return m; }
void go(U on, int p, bool wide, vector<pair<int, char>> &out) {
	out.clear(); int r = p / C, c = p % C; auto is = [&](int r, int c) { return r >= 0 && r < R && c >= 0 && c < C && (on >> bit(r, c) & 1); }; auto fall = [&](int r, int c) { while (!is(r, c)) r--; return bit(r, c); };
	for (int d = -1; d < 2; d += 2) if (c + d >= 0 && c + d < C) { out.push_back({fall(r, c + d), d > 0 ? 'r' : 'l'}); if (is(r + 1, c + d)) out.push_back({bit(r + 1, c + d), d > 0 ? 'R' : 'L'}); }
	if (is(r + 1, c)) out.push_back({bit(r + 1, c), 'u'}); if (r > 0) out.push_back({fall(r - 1, c), 'd'}); if (!wide) return;
	const int B = 5; bool seen[R + 2][C][8] = {}; vector<array<int, 3>> q; auto add = [&](int r, int c, int b) { b = min(b, B); if (r < 0 || r > R || c < 0 || c >= C || seen[r][c][b]) return; seen[r][c][b] = true; q.push_back({r, c, b}); };
	add(r, c, B - 1); add(r + 1, c, B - 1);
	for (size_t i = 0; i < q.size(); i++) { auto [r, c, b] = q[i]; if (is(r, c)) out.push_back({bit(r, c), 'x'}); if (b > 0) add(r, c - 1, b - 1), add(r, c + 1, b - 1); add(r - 1, c, b + 1); }
}
bool lit(U on, int b) { for (b += C; b < R * C; b += C) if (on >> b & 1) return false; return true; }
struct Solver {
	const Room &g; bool wide; U own = (1ull << C) - 1; unordered_map<string, map<int, vector<int>>> kept; size_t looked = 0;
	Solver(const Room &g, bool w) : g(g), wide(w) { for (int b : g.beds) own |= 1ull << b; for (int b : g.buds) own |= 1ull << b; }
	map<int, string> ways(const string &laws, int from) { U on = told(g, laws) | own; vector<int> q{from}; map<int, string> w{{from, ""}}; vector<pair<int, char>> to; for (size_t i = 0; i < q.size(); i++) { go(on, q[i], wide, to); for (auto &t : to) if (!w.count(t.first)) w[t.first] = w[q[i]] + t.second, q.push_back(t.first); } return w; }
	U spots(const string &laws, int from) {                              // the beds, then the buds, that can be come to
		auto &m = kept[laws]; auto it = m.find(from); if (it == m.end()) { U on = told(g, laws) | own, seen = 1ull << from; vector<int> q{from}; vector<pair<int, char>> to; for (size_t i = 0; i < q.size(); i++) { go(on, q[i], wide, to); for (auto &t : to) if (!(seen >> t.first & 1)) seen |= 1ull << t.first, q.push_back(t.first); } int o = 0; for (int i = 0; i < (int)g.beds.size(); i++) if (seen >> g.beds[i] & 1) o |= 1 << i; for (int i = 0; i < (int)g.buds.size(); i++) if ((seen >> g.buds[i] & 1) && lit(on, g.buds[i])) o |= 1 << (i + g.beds.size()); it = m.insert({from, {o}}).first; } return it->second[0];
	}
	// fewest seeds planted and taken up; -1 if it cannot be, -2 if there is too much to look at
	int solve(string *way = nullptr, size_t cap = 400000) {
		struct N { string s; int at, from; char what; int d; }; vector<N> q{{"", 0, -1, 0, 0}}; unordered_set<string> seen; int B = g.beds.size(), all = (1 << g.buds.size()) - 1;
		for (size_t i = 0; i < q.size(); i++) {
			if (q.size() > cap) return -2; N x = q[i]; string laws; for (size_t k = 1; k < x.s.size(); k += 2) laws += x.s[k]; U to = spots(laws, x.at); if (int(to >> B) == all) { looked = q.size(); if (way) *way = tell(q, i); return x.d; }
			string key = x.s + char(' ' + x.at); if (!seen.insert(key).second) continue;
			for (int b = 0; b < B; b++) if (to >> b & 1) { size_t p = string::npos; for (size_t k = 0; k < x.s.size(); k += 2) if (x.s[k] == 'a' + b) p = k;
				if (p != string::npos) { N y{x.s, g.beds[b], (int)i, '-', x.d + 1}; y.s.erase(p, 2); if (!seen.count(y.s + char(' ' + y.at))) q.push_back(y); }
				else for (char k : g.seeds) if (laws.find(k) == string::npos) { N y{x.s + char('a' + b) + k, g.beds[b], (int)i, k, x.d + 1}; if (!seen.count(y.s + char(' ' + y.at))) q.push_back(y); } }
		}
		looked = q.size(); return -1;
	}
	string tell(auto &q, int i) {                                        // the moves; + and a digit: planted; -: taken up; *: a bud touched
		vector<int> c; for (int k = i; k >= 0; k = q[k].from) c.push_back(k); reverse(c.begin(), c.end()); string o;
		for (size_t n = 0; n < c.size(); n++) { auto &x = q[c[n]]; if (x.what) o += x.what == '-' ? string("-") : string("+") + x.what; string laws; for (size_t k = 1; k < x.s.size(); k += 2) laws += x.s[k]; int at = x.at;
			if (n + 1 < c.size()) { o += ways(laws, at)[q[c[n + 1]].at]; continue; }
			set<int> left(g.buds.begin(), g.buds.end()); while (!left.empty()) { auto w = ways(laws, at); int to = -1; for (int b : left) if (w.count(b) && (to < 0 || w[b].size() < w[to].size())) to = b; if (to < 0) return o + "?"; o += w[to] + "*"; at = to; left.erase(to); } }
		return o;
	}
	int opens() {                                                        // how many orders of laws open the room, from any of its beds
		int n = 0, B = g.beds.size(), all = (1 << g.buds.size()) - 1; function<void(string)> f = [&](string l) { bool ok = false; for (int b : g.beds) ok |= int(spots(l, b) >> B) == all; n += ok; if ((int)l.size() < B) for (char k : g.seeds) if (l.find(k) == string::npos) f(l + k); }; f(""); return n;
	}
};
bool sound(const Room &g) { set<int> s; for (auto *v : {&g.beds, &g.buds}) for (int b : *v) { if (b < 0 || b >= R * C || !s.insert(b).second) return false; for (int o : s) if (o != b && o / C == b / C && abs(o - b) < 1) return false; } for (int b : g.buds) for (int o : s) if (o != b && o % C == b % C && o > b) return false; int n = __builtin_popcountll(g.m); return n >= 6 && n <= 20; }
double worth(const Room &g, int most) {
	if (!sound(g)) return -1; Solver w(g, true); int b = w.solve(nullptr, 40000); if (b == 0) return -0.5; if (b < 0) return b == -2 ? 0.5 : 0; string way; Solver s(g, false); int a = s.solve(&way, 80000); if (a < 0) return 1 + b; return (way.find(string("+") + g.seeds.back()) == string::npos ? 60 : 100) +       // the newest seed is to be needed
		 10.0 * min(b, most) - 14.0 * (a - b) - 6.0 * max(0, a - most) - 7 * log2(w.opens()) - 0.1 * __builtin_popcountll(g.m);
}
void print(const Room &g) {
	Solver s(g, false), w(g, true); string way; int a = s.solve(&way, 4000000), b = w.solve(nullptr, 4000000); printf("# sure %d | wide %d | orders that open it %d | states %d\n# way %s\n", a, b, w.opens(), (int)s.looked, way.c_str());
	for (int r = R - 1; r; r--) { printf("row "); for (int c = 0; c < C; c++) putchar(g.m >> bit(r, c) & 1 ? '#' : '.'); puts(""); } for (int b : g.beds) printf("bed %d %d\n", b / C, b % C); for (int b : g.buds) printf("bud %d %d\n", b / C, b % C); printf("seeds %s\n", g.seeds.c_str()); if (!g.base.empty()) printf("base %s\n", g.base.c_str());
}
int main(int n, char **v) {
	Room g; if (string(v[1]) == "check") { string l; int r = R - 1; while (getline(cin, l)) { stringstream s(l); string k; int a, b; s >> k; if (k == "row") { s >> k; for (int c = 0; c < C; c++) if (k[c] == '#') g.m |= 1ull << bit(r, c); r--; } else if (k == "bed" || k == "bud") { s >> a >> b; (k == "bed" ? g.beds : g.buds).push_back(bit(a, b)); } else if (k == "seeds") s >> g.seeds; else if (k == "base") s >> g.base; } print(g); return 0; }
	rng.seed(atoi(v[1])); double secs = atof(v[2]); string seeds = v[3]; int beds = atoi(v[4]), buds = atoi(v[5]), most = atoi(v[6]); string base = n > 7 ? v[7] : ""; auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	auto strip = [&] { U m = 0; int r = 1 + rnd(R - 1), c = rnd(C), w = 1 + rnd(3); for (int x = c; x < min(C, c + w); x++) m |= 1ull << bit(r, x); return m; };
	// buds for a room: those of its cells that are to be reached, and are in the light, under one full order and as few others as can be
	auto bloom = [&](Room &g) {
		U own = (1ull << C) - 1; for (int b : g.beds) own |= 1ull << b; vector<string> all; vector<U> can, may; vector<int> dear; function<void(string)> f = [&](string l) { all.push_back(l); if ((int)l.size() < beds) for (char k : g.seeds) if (l.find(k) == string::npos) f(l + k); }; f("");
		// can: what anyone reaches; may: what the skilled do. An order without the newest seed must leave a bud shut
		for (auto &l : all) for (bool wide : {false, true}) { U on = told(g, l) | own, seen = 1; vector<int> q{0}; vector<pair<int, char>> to; for (size_t i = 0; i < q.size(); i++) { go(on, q[i], wide, to); for (auto &t : to) if (!(seen >> t.first & 1)) seen |= 1ull << t.first, q.push_back(t.first); } U ok = 0; for (int b = 0; b < R * C; b++) if ((seen >> b & 1) && !(own >> b & 1 && b >= C) && lit(on, b)) ok |= 1ull << b; (wide ? may : can).push_back(ok); if (wide) dear.push_back((l.find(g.seeds.back()) == string::npos && !getenv("SPARE") ? 5 : 1) * ((int)l.size() < beds ? 3 : 1)); }
		int least = 1e9; vector<int> best; for (int t = 0; t < 14; t++) { int h; do h = rnd(all.size()); while ((int)all[h].size() < beds || all[h].find(g.seeds.back()) == string::npos); vector<int> have; vector<char> in(all.size(), 1); int n = all.size();
			for (int k = 0; k < buds; k++) { int bb = -1, bn = 1e9; for (int b = 1; b < R * C; b++) if (can[h] >> b & 1) { bool ok = true; for (int o : have) if (o % C == b % C) ok = false; for (int o : g.beds) if (o == b || (o % C == b % C && o > b)) ok = false; if (!ok) continue; int m = 0; for (size_t i = 0; i < all.size(); i++) m += in[i] && (may[i] >> b & 1) ? dear[i] : 0; m = m * 8 + rnd(8); if (m < bn) bn = m, bb = b; } if (bb < 0) break; have.push_back(bb); n = 0; for (size_t i = 0; i < all.size(); i++) if ((in[i] = in[i] && (may[i] >> bb & 1))) n += dear[i]; }
			for (size_t i = 0; i < all.size(); i++) if (in[i] && dear[i] > 1) n += 50;      // open with a seed to spare, or without the one the room is named for
			if ((int)have.size() == buds && n < least) least = n, best = have; } g.buds = best; if (best.empty()) return false;
		Solver w(g, true); int B = g.beds.size(), full = (1 << g.buds.size()) - 1;      // and once more with the buds' own ledges, that one can hop from
		g.leaks = 0; for (size_t i = 0; i < all.size(); i++) if (dear[i] > 1) { bool open = int(w.spots(all[i], 0) >> B) == full; for (int b : g.beds) open |= int(w.spots(all[i], b) >> B) == full; g.leaks += open; }
		return true; };
	auto fresh = [&] { Room g; do { g = Room(); g.seeds = seeds; g.base = base; for (int k = 0; k < 6; k++) g.m |= strip(); for (int k = 0; k < beds; k++) g.beds.push_back(k ? rnd(R * C) : rnd(C)); } while (!bloom(g)); return g; };
	// no shortcut for the skilled, and the newest seed, that the room is named for, cannot be spared
	auto rate = [&](const Room &g) { double w = worth(g, most) - (g.leaks ? 20 + 5 * min(g.leaks, 12) : 0); int a = Solver(g, false).solve(nullptr, 400000); if (a < 1) return w; Room old = g; old.seeds.pop_back();
		int b = Solver(old, true).solve(nullptr, 400000); if (b >= 0 && b <= a - (getenv("SPARE") != nullptr)) w -= 25; if (a != Solver(g, true).solve(nullptr, 400000)) w -= 25; return w; };
	Room best = fresh(); double top = -99;
	while (gone() < secs) {
		Room a = fresh(); double s = rate(a), t1 = gone(), len = secs / 4;
		while (gone() < min(secs, t1 + len)) {
			Room b = a; for (int k = 1 + rnd(2); k--;) { int q = rnd(10); if (q < 3) { auto &x = b.beds[rnd(beds)]; x = rnd(2) ? rnd(R * C) : x + (rnd(2) ? 1 : -1); } else if (q < 5) b.m ^= strip(); else b.m ^= 1ull << bit(1 + rnd(R - 1), rnd(C)); }
			bool in = true; for (int x : b.beds) in &= x >= 0 && x < R * C; if (!in || !bloom(b)) continue;
			double w = rate(b), T = 8.0 * (1 - (gone() - t1) / len) + 0.05; if (w >= s || exp((w - s) / T) * 1000 > rnd(1000)) a = b, s = w; if (s > top) top = s, best = a;
		}
	}
	print(best);
}
