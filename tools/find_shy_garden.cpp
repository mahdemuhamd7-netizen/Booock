// Finds the beds of book 13 (docs/BOOK13_LAST_GARDEN.md). What he turns his back on changes. A plant has a crown to
// stand on, at one of the heights from its soil up to its top. Whenever he turns after FAR cells or more one way, every
// plant now behind him takes a step: a growing one up, and from its top to the soil; a fleeing one down, and from the
// soil to its top. A gold one (way 2) grows too, but only when he turns to face it. A turn made sooner changes nothing. What is before him, or in his own column, stays. Buds are opened by hand.
// g++ -O2 -std=c++17 -o find tools/find_shy_garden.cpp
// find SEED SECONDS PLANTS BUDS MOST_TURNS KINDS [from < garden]      from: each climb starts from it; KINDS 1 growing only, 2 fleeing too, 3 gold too; prints the best garden found
// find check < garden
// "Sure" moves are those anyone can make; "wide" ones all that a skilled player might, steering, turning and dashing in the air.
// A garden is good when both need as many heeded turns at the least, no state the wide ones reach is shut in, and the
// shortest walk through it makes many turns, in many places, and few of those that change nothing.
#include <bits/stdc++.h>
using namespace std;
const int R = 6, C = 12, FAR = 3;                       // rows one can stand on, 0 the ground
mt19937 rng;
int rnd(int n) { return rng() % n; }
struct Plant { int c, b, top, way, at; };      // column, the row of its soil, how high it gets, 1 or -1 (2: gold), its height now
struct Garden { int L = 1; char bo[R][C]; vector<Plant> p; vector<array<int, 2>> bud; };   // bud: row, column
struct Play {
	const Garden &g; int nm = 1; vector<int> mul; vector<array<unsigned short, R>> top;
	vector<vector<array<int, 2>>> turned;      // by state of the plants: by his column, after a turn left or right
	Play(const Garden &q) : g(q) {
		for (auto &p : g.p) mul.push_back(nm), nm *= p.top + 1;
		top.resize(nm); turned.assign(nm, vector<array<int, 2>>(C));
		for (int m = 0; m < nm; m++) {
			for (int r = 0; r < R; r++) { top[m][r] = 0; for (int c = 0; c < C; c++) if (r == 0 || g.bo[r][c] == '#') top[m][r] |= 1 << c; }
			for (size_t i = 0; i < g.p.size(); i++) top[m][g.p[i].b + h(m, i)] |= 1 << g.p[i].c;
			for (int c = 0; c < C; c++) for (int f = 0; f < 2; f++) {
				int n = m;
				for (size_t i = 0; i < g.p.size(); i++) if (g.p[i].way == 2 ? (f ? g.p[i].c > c : g.p[i].c < c) : (f ? g.p[i].c < c : g.p[i].c > c)) { int k = g.p[i].top + 1, a = h(m, i); n += ((a + (g.p[i].way == 2 ? 1 : g.p[i].way) + k) % k - a) * mul[i]; }
				turned[m][c][f] = n;
			}
		}
	}
	int h(int m, int i) const { return m / mul[i] % (g.p[i].top + 1); }
	bool on(int r, int c, int m) const { return top[m][r] >> c & 1; }
	int size() const { return R * C * 2 * (FAR + 1) * nm << g.L; }
	int id(int r, int c, int f, int n, int m, int w) const { return ((((r * C + c) * 2 + f) * (FAR + 1) + n) * nm + m) << g.L | w; }   // n: how far this way
	int fall(int r, int c, int m) const { while (!on(r, c, m)) r--; return r; }
	struct To { int s; char m; int turns; };
	void go(int st, bool wide, vector<To> &out) const {
		out.clear(); int w = st & ((1 << g.L) - 1), x = st >> g.L, m = x % nm; x /= nm; int e = x % (FAR + 1); x /= FAR + 1; int f = x & 1, c = x / 2 % C, r = x / 2 / C;
		for (int d = 0; d < 2; d++) {
			int n = c + (d ? 1 : -1); if (n < 0 || n >= C) continue;
			bool t = d != f && e == FAR; int k = t ? turned[m][n][d] : m, far = d == f ? min(e + 1, FAR) : 1;
			out.push_back({id(fall(r, n, k), n, d, far, k, w), d ? 'r' : 'l', t});
			if (r + 1 < R && on(r + 1, n, k)) out.push_back({id(r + 1, n, d, far, k, w), d ? 'R' : 'L', t});
		}
		if (r + 1 < R && on(r + 1, c, m)) out.push_back({id(r + 1, c, f, e, m, w), 'u', 0});
		if (r > 0) out.push_back({id(fall(r - 1, c, m), c, f, e, m, w), 'd', 0});
		for (int i = 0; i < g.L; i++) if (g.bud[i][0] == r && g.bud[i][1] == c && !(w >> i & 1)) out.push_back({id(r, c, f, e, m, w | 1 << i), 'w', 0});
		if (!wide) return;
		static vector<array<int, 7>> q; static vector<int> seen; static int now = 0; q.clear(); now++;
		if ((int)seen.size() < R * C * 48 * nm) seen.assign(R * C * 48 * nm, 0);
		auto add = [&](int r, int c, int f, int e, int m, int b, int t) { b = min(b, 5); if (r < 0 || r >= R) return; int &k = seen[((((r * C + c) * 2 + f) * 4 + e) * 6 + b) * nm + m]; if (k != now) k = now, q.push_back({r, c, f, e, m, b, t}); };
		add(r, c, f, e, m, 4, 0); add(r + 1, c, f, e, m, 4, 0);      // two cells of a jump and two of a dash
		for (size_t i = 0; i < q.size(); i++) {
			auto [r, c, f, e, m, b, t] = q[i];
			if (on(r, c, m)) out.push_back({id(r, c, f, e, m, w), 'x', t});
			if (b > 0) for (int d = 0; d < 2; d++) { int n = c + (d ? 1 : -1); if (n >= 0 && n < C) { bool u = d != f && e == FAR; add(r, n, d, d == f ? min(e + 1, FAR) : 1, u ? turned[m][n][d] : m, b - 1, t + u); } }
			add(r - 1, c, f, e, m, b + 1, t);
		}
	}
	int start() const { int m = 0; for (size_t i = 0; i < g.p.size(); i++) m += g.p[i].at * mul[i]; return id(0, 0, 1, 0, m, 0); }
	// one cheapest way, a turn that is heeded costing `price` moves. Gives the turns * price + the moves
	int best(bool wide, string *way = nullptr, vector<int> *seen = nullptr, vector<int> *through = nullptr, int price = 200) const {
		vector<int> cost(size(), INT_MAX), from; string by; if (way) from.assign(size(), -1), by.assign(size(), ' ');
		int goal = (1 << g.L) - 1, got = -1, st = start(); vector<vector<int>> q(1); vector<To> out; cost[st] = 0; q[0].push_back(st);
		for (size_t k = 0; k < q.size(); k++) for (size_t i = 0; i < q[k].size(); i++) {
			int a = q[k][i]; if (cost[a] != (int)k) continue;
			if (seen) seen->push_back(a);
			if ((a & goal) == goal) { if (got < 0) { got = a; if (!seen) goto done; } continue; }
			go(a, wide, out);
			for (auto &o : out) { size_t n = k + 1 + o.turns * price; if ((int)n < cost[o.s]) { cost[o.s] = n; if (way) from[o.s] = a, by[o.s] = o.m; if (q.size() <= n) q.resize(n + 1); q[n].push_back(o.s); } }
		}
	done:
		if (got < 0) return -1;
		if (way) { for (int a = got; from[a] >= 0; a = from[a]) { *way += by[a]; if (through) through->push_back(a); } reverse(way->begin(), way->end()); }
		return cost[got];
	}
	int dead() const {
		vector<int> all, q; best(true, nullptr, &all); int goal = (1 << g.L) - 1, left = 0; vector<char> ok(size(), 0); vector<vector<int>> back(size()); vector<To> out;
		for (int a : all) { if ((a & goal) == goal) { ok[a] = 1; q.push_back(a); continue; } go(a, false, out); for (auto &o : out) back[o.s].push_back(a); }
		for (size_t i = 0; i < q.size(); i++) for (int b : back[q[i]]) if (!ok[b]) ok[b] = 1, q.push_back(b);
		for (int a : all) left += !ok[a];
		return left;
	}
};
bool sound(const Garden &g) {
	for (size_t i = 0; i < g.p.size(); i++) {
		auto &p = g.p[i]; if (p.c < 1 || p.b + p.top >= R || (p.b && g.bo[p.b][p.c] != '#')) return false;
		for (int r = p.b + 1; r <= p.b + p.top; r++) if (g.bo[r][p.c] == '#') return false;
		for (size_t j = 0; j < i; j++) if (g.p[j].c == p.c) return false;
	}
	for (int i = 0; i < g.L; i++) {
		auto [r, c] = g.bud[i]; if (r == 0 || c == 0) return false;
		bool stands = g.bo[r][c] == '#'; for (auto &p : g.p) stands |= p.c == c && r > p.b && r <= p.b + p.top;
		if (!stands) return false;
		for (int j = 0; j < i; j++) if (abs(g.bud[j][1] - c) < 2 && abs(g.bud[j][0] - r) < 2) return false;
	}
	return true;
}
struct Walk { string way; int turns = 0, idle = 0, high = 0; set<int> where; };
Walk shortest(const Garden &g) {
	Play p(g); Walk k; vector<int> st; if (p.best(false, &k.way, nullptr, &st, 0) < 0) return k;
	reverse(st.begin(), st.end()); st.insert(st.begin(), p.start());
	for (size_t i = 0; i < k.way.size(); i++) {
		int a = (st[i] >> g.L) / p.nm, b = (st[i + 1] >> g.L) / p.nm / (FAR + 1), e = a % (FAR + 1); a /= FAR + 1;
		if ((a & 1) == (b & 1)) continue;
		if (e < FAR) { k.idle++; continue; }
		k.turns++; k.where.insert(b / 2 % C); k.high += b / 2 / C > 0;
	}
	return k;
}
int GOLD = 0;                                           // how many gold ones the room is to have
double worth(const Garden &g, int cap) { Walk k = shortest(g); int gold = 0; for (auto &p : g.p) gold += p.way == 2; return -15.0 * max(0, GOLD - gold) + 10.0 * min(k.turns, cap) - 12.0 * max(0, k.turns - cap) + 3.0 * k.where.size() + 2.0 * k.high - 5.0 * k.idle + 0.2 * min<int>(k.way.size(), 70); }
void report(const Garden &g) {
	Play p(g); int a = p.best(false), b = p.best(true); Walk k = shortest(g);
	printf("# sure %d turns %d moves | fewest turns: sure %d, wide %d | turns that change nothing %d | shut in %d\n# way %s\n", k.turns, (int)k.way.size(), a / 200, b / 200, k.idle, p.dead(), k.way.c_str());
}
void print(const Garden &g) {
	for (int r = R - 1; r > 0; r--) { printf("row "); for (int c = 0; c < C; c++) putchar(g.bo[r][c]); printf("\n"); }
	for (auto &p : g.p) printf("plant %d %d %d %d %d\n", p.b, p.c, p.top, p.way, p.at);
	for (auto &b : g.bud) printf("bud %d %d\n", b[0], b[1]);
}
int main(int n, char **v) {
	Garden g; memset(g.bo, '.', sizeof g.bo);
	bool check = n > 1 && string(v[1]) == "check", from = n > 7 && string(v[7]) == "from";
	if (check || from) {
		string l, k; int row = R - 1;
		while (getline(cin, l)) {
			istringstream i(l); if (!(i >> k) || k[0] == '#') continue;
			if (k == "row") { string x; i >> x; for (int c = 0; c < C; c++) g.bo[row][c] = x[c]; row--; }
			if (k == "plant") { Plant p; i >> p.b >> p.c >> p.top >> p.way >> p.at; g.p.push_back(p); }
			if (k == "bud") { int r, c; i >> r >> c; g.bud.push_back({r, c}); }
		}
		g.L = g.bud.size(); if (!sound(g)) puts("# not sound");
		if (check) { report(g); return 0; }
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]); int np = atoi(v[3]), L = atoi(v[4]), cap = atoi(v[5]), kinds = atoi(v[6]); GOLD = kinds > 2;
	auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	auto fix = [&](Garden &g) { for (auto &p : g.p) { p.top = min(p.top, R - 1 - p.b); p.at = min(p.at, p.top); if (p.b) g.bo[p.b][p.c] = '#'; for (int r = p.b + 1; r <= p.b + p.top; r++) g.bo[r][p.c] = '.'; } };
	auto way = [&] { int k = rnd(kinds); return k == 2 ? 2 : k ? -1 : 1; };
	auto plant = [&] { Plant p; p.c = 1 + rnd(C - 1); p.b = rnd(3) ? 0 : 1 + rnd(3); p.top = 1 + rnd(4); p.way = way(); p.at = rnd(p.top + 1); return p; };
	double tops = -1; Garden top = g;
	// the sure moves first, as they are quick to try: the wide ones only when it could be better than what there is
	auto score = [&](const Garden &g, double now) -> double {
		if (!sound(g)) return -1;
		Play p(g); int a = p.best(false);
		if (a < 0) { vector<int> all; p.best(false, nullptr, &all); int most = 0; for (int x : all) most = max(most, __builtin_popcount(x & ((1 << g.L) - 1))); return 0.1 + most; }
		int t = a / 200; if (t == 0) return 4;
		double x = max(4.0, 1 + min(t, cap) * 4 + worth(g, cap)); if (x < now) return x * 0.5;
		if (p.best(true) / 200 != t) return x * 0.5;
		return p.dead() ? x * 0.7 : x;
	};
	while (gone() < secs) {
		Garden s = g; s.L = L; if (!from) for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) s.bo[r][c] = rnd(10) < 2 ? '#' : '.';
		for (int i = from ? np : 0; i < np; i++) s.p.push_back(plant());
		if (from && GOLD) s.p[rnd(np)].way = 2;
		for (int i = from ? L : 0; i < L; i++) { int r = 2 + rnd(R - 2), c = 1 + rnd(C - 1); s.bud.push_back({r, c}); s.bo[r][c] = '#'; }
		fix(s); double now = score(s, 0); int still = 0;
		while (still < 3000 && gone() < secs) {
			Garden q = s;
			for (int m = 1 + rnd(3); m--;) {
				int i = rnd(np), r = 1 + rnd(R - 1), c = rnd(C);
				switch (rnd(8)) {
				case 0: case 1: q.bo[r][c] = q.bo[r][c] == '#' ? '.' : '#'; break;
				case 2: q.p[i] = plant(); break;
				case 3: q.p[i].at = rnd(q.p[i].top + 1); break;
				case 4: q.p[i].top = 1 + rnd(4); break;
				case 5: q.p[i].way = way(); break;
				case 6: q.p[i].c = 1 + rnd(C - 1); break;
				case 7: { int k = rnd(L), y = 1 + rnd(R - 1), x = 1 + rnd(C - 1); q.bud[k] = {y, x}; if (rnd(2)) q.bo[y][x] = '#'; break; }
				}
			}
			fix(q); double e = score(q, now);
			if (e >= now || rnd(500) == 0) { if (e > now + 0.01) still = 0; s = q; now = e; } still++;
			if (now > tops) tops = now, top = s;
		}
	}
	int want = Play(top).best(true) / 200; double worthy = worth(top, cap);
	auto fine = [&](const Garden &q) { if (!sound(q)) return false; Play p(q); int a = p.best(true), b = p.best(false); return a >= 0 && b >= 0 && a / 200 == want && b / 200 == want && worth(q, cap) >= worthy - 0.3 && p.dead() == 0; };
	if (fine(top)) {
		for (size_t i = 0; i < top.p.size();) { Garden q = top; q.p.erase(q.p.begin() + i); if (fine(q)) top = q; else i++; }
		for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) if (top.bo[r][c] == '#') { Garden q = top; q.bo[r][c] = '.'; if (fine(q)) top = q; }
	}
	report(top); print(top);
}
