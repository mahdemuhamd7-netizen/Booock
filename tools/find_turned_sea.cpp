// Finds the harbours of book 12 (docs/BOOK12_TURNED_SEA.md). The sea hangs over a harbour and is cut in basins side by
// side, each filled from the top down to its own level. In the air he falls down and stands on floors; in the water he
// falls up and stands under them. A tap pours one row of water from one basin into another, never making or losing any,
// and what he stands in may change under him. Lights are lit by hand, some from a floor and some from under one.
// g++ -O2 -std=c++17 -o find tools/find_turned_sea.cpp
// find SEED SECONDS BASINS TAPS LIGHTS WALLS MOST_POURS [FLOATS]      prints the best harbour found
// find check < harbour
// "Sure" moves are those anyone can make; "wide" ones all that a skilled player might, steering in the air and at the
// face of the water. A harbour is good when both need as many pours, and no state the wide ones reach is shut in.
#include <bits/stdc++.h>
using namespace std;
const int R = 4, C = 12, MZ = 4;
mt19937 rng;
int rnd(int n) { return rng() % n; }
struct Sea {
	int Z = 2, L = 1;
	char fl[R + 1][C];                     // '#' a floor under row r (row 0 lies on the ground, R is the sea's bed)
	char wall[R][C];                       // at the right edge of the column: 1 a wall, 2 + z a gate on a float, shut while basin z has water at its row
	char it[R][C];                         // ' ', 't' tap, '*' light
	int side[R][C], a[R][C], b[R][C];      // 0 on the floor, 1 under the ceiling; a tap pours from a into b
	int at[MZ];                            // the lowest row with water in it, R for none
};
struct Play {
	const Sea &s; int W, nm = 1, nr = 0, rec[R][C]; vector<array<int, MZ>> lv;
	Play(const Sea &q) : s(q), W(C / q.Z) {
		for (int z = 0; z < s.Z; z++) nm *= R + 1;
		lv.resize(nm); for (int m = 0; m < nm; m++) { int x = m; for (int z = 0; z < s.Z; z++) lv[m][z] = x % (R + 1), x /= R + 1; }
		for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) rec[r][c] = s.it[r][c] == '*' ? nr++ : -1;
	}
	int code(const array<int, MZ> &l) const { int m = 0; for (int z = s.Z; z--;) m = m * (R + 1) + l[z]; return m; }
	bool wet(int r, int c, int m) const { return r >= lv[m][c / W]; }
	int size() const { return R * C * nm << s.L; }
	int id(int r, int c, int m, int w) const { return ((r * C + c) * nm + m) << s.L | w; }
	bool shut(int r, int c, int d, int m) const { int x = min(c, c + d); return x < 0 || x + 1 >= C || s.wall[r][x] == 1 || (s.wall[r][x] > 1 && r >= lv[m][s.wall[r][x] - 2]); }
	int settle(int r, int c, int m) const {
		if (wet(r, c, m)) while (s.fl[r + 1][c] != '#') r++; else while (s.fl[r][c] != '#') r--;
		return r;
	}
	struct To { int s; char m; int noisy; };
	void air(int r, int c, int m, int w, int budget, bool jump, char mv, int noisy, vector<To> &out) const {
		vector<array<int, 3>> q{{r, c, budget}}; set<array<int, 3>> seen(q.begin(), q.end());
		auto add = [&](int r, int c, int b) { array<int, 3> n{r, c, min(b, 2)}; if (seen.insert(n).second) q.push_back(n); };
		for (size_t i = 0; i < q.size(); i++) {
			auto [y, x, b] = q[i]; bool u = wet(y, x, m);
			out.push_back({id(settle(y, x, m), x, m, w), mv, noisy});
			for (int d : {-1, 1}) if (b > 0 && !shut(y, x, d, m)) add(y, x + d, wet(y, x + d, m) != u ? 2 : b - 1);
			if (u && s.fl[y + 1][x] != '#') add(y + 1, x, b + 1);
			if (!u && s.fl[y][x] != '#') add(y - 1, x, b + 1);
			if (jump && y == r) {
				if (!u && y + 1 < R && s.fl[y + 1][x] != '#' && wet(y + 1, x, m)) add(y + 1, x, b + 1);
				if (u && y > 0 && s.fl[y][x] != '#' && !wet(y - 1, x, m)) add(y - 1, x, b + 1);
			}
		}
	}
	void go(int st, bool wide, vector<To> &out) const {
		out.clear(); int w = st & ((1 << s.L) - 1), x = st >> s.L, m = x % nm, c = x / nm % C, r = x / nm / C; bool u = wet(r, c, m);
		for (int d : {-1, 1}) if (!shut(r, c, d, m)) out.push_back({id(settle(r, c + d, m), c + d, m, w), d < 0 ? 'l' : 'r', 0});
		if (!u && r + 1 < R && s.fl[r + 1][c] != '#' && wet(r + 1, c, m)) out.push_back({id(settle(r + 1, c, m), c, m, w), 'j', 0});
		if (u && r > 0 && s.fl[r][c] != '#' && !wet(r - 1, c, m)) out.push_back({id(settle(r - 1, c, m), c, m, w), 'j', 0});
		if (wide) air(r, c, m, w, 2, true, 'x', 0, out);
		if (s.side[r][c] != u) return;
		if (s.it[r][c] == '*' && !(w >> rec[r][c] & 1)) out.push_back({id(r, c, m, w | 1 << rec[r][c]), 'w', 0});
		if (s.it[r][c] == 't') {
			auto l = lv[m]; int a = s.a[r][c], b = s.b[r][c];
			if (l[a] < R && l[b] > 0) { l[a]++, l[b]--; int n = code(l); out.push_back({id(settle(r, c, n), c, n, w), '*', 1}); if (wide && wet(r, c, n) != u) air(r, c, n, w, 1, false, '*', 1, out); }
		}
	}
	int start() const { array<int, MZ> l{}; for (int z = 0; z < s.Z; z++) l[z] = s.at[z]; int m = code(l); return id(settle(0, 0, m), 0, m, 0); }
	int best(bool wide, string *way = nullptr, vector<int> *seen = nullptr, vector<int> *through = nullptr) const {
		vector<int> cost(size(), INT_MAX), from; string by; if (way) from.assign(size(), -1), by.assign(size(), ' ');
		int goal = (1 << s.L) - 1, got = -1, st = start(); vector<vector<int>> q(1); vector<To> out; cost[st] = 0; q[0].push_back(st);
		for (size_t k = 0; k < q.size(); k++) for (size_t i = 0; i < q[k].size(); i++) {
			int a = q[k][i]; if (cost[a] != (int)k) continue;
			if (seen) seen->push_back(a);
			if ((a & goal) == goal) { if (got < 0) { got = a; if (!seen) goto done; } continue; }
			go(a, wide, out);
			for (auto &o : out) { size_t n = k + 1 + o.noisy * 200; if ((int)n < cost[o.s]) { cost[o.s] = n; if (way) from[o.s] = a, by[o.s] = o.m; if (q.size() <= n) q.resize(n + 1); q[n].push_back(o.s); } }
		}
	done:
		if (got < 0) return -1;
		if (way) { for (int a = got; from[a] >= 0; a = from[a]) { *way += by[a]; if (through) through->push_back(a); } reverse(way->begin(), way->end()); }
		return cost[got];
	}
	int dead() const {
		vector<int> all, q; best(true, nullptr, &all); int goal = (1 << s.L) - 1, left = 0; vector<char> ok(size(), 0); vector<vector<int>> back(size()); vector<To> out;
		for (int a : all) { if ((a & goal) == goal) { ok[a] = 1; q.push_back(a); continue; } go(a, false, out); for (auto &o : out) back[o.s].push_back(a); }
		for (size_t i = 0; i < q.size(); i++) for (int b : back[q[i]]) if (!ok[b]) ok[b] = 1, q.push_back(b);
		for (int a : all) left += !ok[a];
		return left;
	}
};
// taps used from many places, turned over often, and not the same tap three times running
double worth(const Sea &s) {
	Play p(s); string way; vector<int> st; if (p.best(false, &way, nullptr, &st) < 0) return 0;
	reverse(st.begin(), st.end()); st.insert(st.begin(), p.start()); set<int> taps; int over = 0, again = 0, last = -1, run = 0;
	for (size_t i = 0; i < way.size(); i++) {
		auto up = [&](int a) { int x = a >> s.L; return p.wet(x / p.nm / C, x / p.nm % C, x % p.nm); };
		over += up(st[i]) != up(st[i + 1]);
		if (way[i] == '*') { int at = (st[i] >> s.L) / p.nm; run = last == at ? run + 1 : 0; again += run > 1; last = at; taps.insert(at); }
	}
	return 5.0 * taps.size() + 2.0 * min(over, 14) - 6.0 * again;
}
bool sound(const Sea &s) {
	int n = 0;
	for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) {
		char i = s.it[r][c]; n += i == '*';
		if (i != ' ' && (c == 0 || s.fl[r + s.side[r][c]][c] != '#')) return false;
		if (i == 't' && s.a[r][c] == s.b[r][c]) return false;
	}
	return n == s.L;
}
void report(const Sea &s) {
	Play p(s); string way; int a = p.best(false, &way), b = p.best(true);
	printf("# sure %d pours %d moves | wide %d pours %d moves | shut in %d\n# way %s\n", a / 200, a % 200, b / 200, b % 200, p.dead(), way.c_str());
	vector<int> all; p.best(false, nullptr, &all); set<int> top; for (int x : all) { int at = (x >> s.L) / p.nm; if (at / C == R - 1 && p.wet(R - 1, at % C, (x >> s.L) % p.nm)) top.insert(at % C); }
	printf("# stands under the sea's bed at"); for (int c : top) printf(" %d", c); printf("\n");
}
void print(const Sea &s) {
	printf("levels"); for (int z = 0; z < s.Z; z++) printf(" %d", s.at[z]); printf("\n");
	for (int r = R - 1; r > 0; r--) { printf("row "); for (int c = 0; c < C; c++) putchar(s.fl[r][c]); printf("\n"); }
	for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) {
		if (s.wall[r][c] == 1) printf("wall %d %d\n", r, c);
		if (s.wall[r][c] > 1) printf("float %d %d %d\n", r, c, s.wall[r][c] - 2);
		if (s.it[r][c] == 't') printf("tap %d %d %d %d %d\n", r, c, s.side[r][c], s.a[r][c], s.b[r][c]);
		if (s.it[r][c] == '*') printf("light %d %d %d\n", r, c, s.side[r][c]);
	}
}
void bare(Sea &s) { memset(s.fl, '.', sizeof s.fl); memset(s.fl[0], '#', C); memset(s.fl[R], '#', C); memset(s.wall, 0, sizeof s.wall); memset(s.it, ' ', sizeof s.it); memset(s.side, 0, sizeof s.side); memset(s.a, 0, sizeof s.a); memset(s.b, 0, sizeof s.b); }
int main(int n, char **v) {
	Sea s; bare(s);
	if (n > 1 && string(v[1]) == "check") {
		s.L = 0; string l, k; int row = R - 1;
		while (getline(cin, l)) {
			istringstream i(l); if (!(i >> k) || k[0] == '#') continue;
			int r, c;
			if (k == "levels") { s.Z = 0; while (i >> s.at[s.Z]) s.Z++; }
			else if (k == "row") { string x; i >> x; for (int c = 0; c < C; c++) s.fl[row][c] = x[c]; row--; }
			else { i >> r >> c; if (k == "wall") s.wall[r][c] = 1; else if (k == "float") { int z; i >> z; s.wall[r][c] = 2 + z; } else { i >> s.side[r][c]; s.it[r][c] = k == "tap" ? 't' : '*'; if (k == "tap") i >> s.a[r][c] >> s.b[r][c]; else s.L++; } }
		}
		if (!sound(s)) puts("# not sound");
		report(s); return 0;
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]); int Z = atoi(v[3]), nt = atoi(v[4]), L = atoi(v[5]), nw = atoi(v[6]), cap = atoi(v[7]); bool floats = n > 8;
	auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	double tops = -1; Sea top = s;
	auto place = [&](Sea &s, char k, int a, int b) { for (int i = 0; i < 40; i++) { int r = rnd(R), c = 1 + rnd(C - 1); if (s.it[r][c] != ' ') continue; s.it[r][c] = k; s.side[r][c] = rnd(2); s.a[r][c] = a; s.b[r][c] = b; s.fl[r + s.side[r][c]][c] = '#'; return; } };
	auto two = [&](int &a, int &b) { a = rnd(Z); do b = rnd(Z); while (a == b); };
	auto score = [&](const Sea &s) -> double {
		if (!sound(s)) return -1;
		Play p(s); int a = p.best(true); if (a < 0) return -1;
		int f = a / 200, b = p.best(false); if (f == 0) return 0.1;
		double x = min(f, cap) * 10 + min(a % 200, 60) * 0.1 - max(0, f - cap) * 10;
		if (b < 0) return x * 0.3;
		if (b / 200 != f) return x * 0.5;
		x = max(1.0, x + worth(s)); if (x < tops - 25) return x;
		if (floats) for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) if (s.wall[r][c] > 1) { Sea q = s; q.wall[r][c] = 0; if (Play(q).best(false) / 200 != f) x += 14; }      // a gate that, taken away, changes the answer
		return p.dead() ? x * 0.7 : x;
	};
	while (gone() < secs) {
		Sea s; bare(s); s.Z = Z; s.L = L;
		for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) s.fl[r][c] = rnd(10) < 6 ? '#' : '.';
		for (int z = 0; z < Z; z++) s.at[z] = rnd(R + 1);
		for (int i = 0; i < nt; i++) { int a, b; two(a, b); place(s, 't', a, b); }
		for (int i = 0; i < L; i++) place(s, '*', 0, 0);
		for (int i = 0; i < nw; i++) s.wall[rnd(R)][rnd(C - 1)] = floats ? 2 + rnd(Z) : 1;
		double now = score(s); int still = 0;
		while (still < 2500 && gone() < secs) {
			Sea q = s;
			for (int m = 1 + rnd(3); m--;) {
				int r = rnd(R), c = rnd(C);
				auto pick = [&](auto ok) { int a = -1, k = 0; for (int i = 0; i < R * C; i++) if (ok(i / C, i % C) && rnd(++k) == 0) a = i; return a; };
				switch (rnd(7)) {
				case 0: case 1: if (r) q.fl[r][c] = q.fl[r][c] == '#' ? '.' : '#'; break;
				case 2: case 3: { int a = pick([&](int r, int c) { return q.it[r][c] != ' '; }); if (a < 0) break; int y = a / C, x = a % C; char k = q.it[y][x]; q.it[y][x] = ' '; place(q, k, q.a[y][x], q.b[y][x]); break; }
				case 4: { int a = pick([&](int r, int c) { return q.it[r][c] == 't'; }); if (a >= 0) two(q.a[a / C][a % C], q.b[a / C][a % C]); break; }
				case 5: { int a = pick([&](int r, int c) { return q.wall[r][c] != 0; }); if (a >= 0) q.wall[a / C][a % C] = 0; if (nw) q.wall[r][rnd(C - 1)] = floats ? 2 + rnd(Z) : 1; break; }
				case 6: q.at[rnd(Z)] = rnd(R + 1); break;
				}
			}
			double e = score(q);
			if (e >= now || rnd(400) == 0) { if (e > now + 0.01) still = 0; s = q; now = e; } still++;
			if (now > tops) tops = now, top = s;
		}
	}
	int want = Play(top).best(true) / 200; double worthy = worth(top);
	auto fine = [&](const Sea &q) { if (!sound(q)) return false; Play p(q); int a = p.best(true), b = p.best(false); return a >= 0 && b >= 0 && a / 200 == want && b / 200 == want && worth(q) >= worthy - 0.1 && p.dead() == 0; };
	if (fine(top)) for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) {
		Sea q = top;
		if (q.wall[r][c]) { q.wall[r][c] = 0; if (fine(q)) top = q; q = top; }
		if (q.it[r][c] == 't') { q.it[r][c] = ' '; if (fine(q)) top = q; q = top; }
		if (r && q.fl[r][c] != '.') { q.fl[r][c] = '.'; if (fine(q)) top = q; q = top; }
	}
	report(top); print(top);
}
