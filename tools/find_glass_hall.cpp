// Finds the halls of book 10 (docs/BOOK10_GLASS_KINGDOM.md). Lamps of red, green and blue hang on rails over a hall
// and shine straight down. A pane of glass is there only while every colour it is made of reaches it: then it bears
// him, or bars him if it stands upright, and lets through its own colours alone. Otherwise the light passes as if it
// were not there. A crank sends one lamp to its next stop. A record is read in light of just its own colour.
// g++ -O2 -std=c++17 -o find tools/find_glass_hall.cpp
// find SEED SECONDS COLS LAMPS CRANKS RECORDS DOORS MIXED MOST_TURNS      prints the best hall found
// find check < hall
// Colours are sets: 1 red, 2 green, 4 blue. As in find_sleeping_street.cpp there are two sets of moves, "sure" and
// "wide", and a hall is good when both need as many turns, and no state the wide ones reach is without a sure way out.
#include <bits/stdc++.h>
using namespace std;
const int R = 3, MC = 16, MK = 5, ML = 4;
mt19937 rng;
int rnd(int n) { return rng() % n; }
struct Hall {
	int C = 13, K = 2, L = 1;
	char fl[R][MC];                 // '#' a grating, '.' none, 'a'.. glass made of the colours 1..7, 'o' dark glass, there while no light is on it
	char wall[R][MC];               // a pane upright at the right edge of the column: its colours, or 0
	char it[R][MC];                 // ' ', '^' step, 't' crank, '<' record
	int arg[R][MC];                 // the crank's lamp, the record's colours
	int hue[MK], wide[MK], n[MK], stop[MK][4];
};
struct Play {
	const Hall &s;
	int C, nm = 1;
	vector<array<array<char, MC>, R>> sp;         // by the lamps' stops: the light over each floor
	vector<array<array<char, MC>, R>> on;         // and whether there is a floor
	vector<array<array<char, MC>, R>> bar;
	int nr = 0, rec[R][MC];
	int stopof(int m, int k) const { for (int q = 0; q < k; q++) m /= s.n[q]; return m % s.n[k]; }
	Play(const Hall &q) : s(q), C(q.C) {
		for (int k = 0; k < s.K; k++) nm *= s.n[k];
		for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) rec[r][c] = s.it[r][c] == '<' ? nr++ : -1;
		sp.resize(nm); on.resize(nm); bar.resize(nm);
		for (int m = 0; m < nm; m++) for (int c = 0; c < C; c++) {
			int l = 0;
			for (int k = 0; k < s.K; k++) { int x = s.stop[k][stopof(m, k)]; if (c >= x && c < x + s.wide[k]) l |= s.hue[k]; }
			for (int r = R - 1; r >= 0; r--) {
				sp[m][r][c] = l;
				bar[m][r][c] = s.wall[r][c] && (l & s.wall[r][c]) == s.wall[r][c];
				int p = s.fl[r][c] == '#' ? 7 : s.fl[r][c] == '.' ? 0 : s.fl[r][c] - 96;
				on[m][r][c] = p == 7 && s.fl[r][c] == '#' ? 1 : s.fl[r][c] == 'o' ? !l : p && (l & p) == p;
				if (on[m][r][c] && s.fl[r][c] != '#' && s.fl[r][c] != 'o') l &= p;
			}
		}
	}
	int size() const { return ((R * C) * nm) << s.L; }
	int id(int r, int c, int m, int w) const { return ((r * C + c) * nm + m) << s.L | w; }
	struct To { int s; char m; int noisy; };
	struct Here { int m, w; };
	bool shut(int r, int i, int j, int m) const { int x = min(i, j); return x < 0 || x + 1 >= C || bar[m][r][x]; }
	bool fl(int r, int i, const Here &h) const { return on[h.m][r][i]; }
	void land(int r, int i, const Here &h, char mv, vector<To> &out) const { out.push_back({id(r, i, h.m, h.w), mv, 0}); }
	void fall(int r, int i, const Here &h, char mv, bool wide, vector<To> &out) const {
		if (r < 0) return;
		if (fl(r, i, h)) land(r, i, h, mv, out); else fall(r - 1, i, h, mv, wide, out);
		if (wide) for (int d : {-1, 1}) if (!shut(r, i, i + d, h.m)) { if (fl(r, i + d, h)) land(r, i + d, h, mv, out); else if (r) fall(r - 1, i + d, h, mv, false, out); }
	}
	void go(int st, bool wide, vector<To> &out) const {
		out.clear();
		Here h; h.w = st & ((1 << s.L) - 1); st >>= s.L; h.m = st % nm; st /= nm;
		int c = st % C, r = st / C, i = c, m = h.m;
		bool step = s.it[r][c] == '^';
		for (int d : {-1, 1}) {
			char walk = d < 0 ? 'l' : 'r', jump = d < 0 ? 'L' : 'R';
			if (!shut(r, i, i + d, m)) {
				if (fl(r, i + d, h)) land(r, i + d, h, walk, out); else if (r) fall(r - 1, i + d, h, walk, wide, out);
				if (!shut(r, i + d, i + 2 * d, m)) {
					if (fl(r, i + 2 * d, h)) land(r, i + 2 * d, h, jump, out); else if (wide && r) fall(r - 1, i + 2 * d, h, jump, true, out);
					if (wide && step && !shut(r, i + 2 * d, i + 3 * d, m) && fl(r, i + 3 * d, h)) land(r, i + 3 * d, h, jump, out);
				}
			}
			if (wide && step && r + 1 < R && !shut(r + 1, i, i + d, m)) {
				if (fl(r + 1, i + d, h)) land(r + 1, i + d, h, 'u', out);
				if (!shut(r + 1, i + d, i + 2 * d, m) && fl(r + 1, i + 2 * d, h)) land(r + 1, i + 2 * d, h, 'u', out);
			}
		}
		if (r) fall(r - 1, i, h, 'd', wide, out);
		if (step && fl(r + 1, i, h)) land(r + 1, i, h, 'u', out);
		char x = s.it[r][c]; int k = s.arg[r][c];
		if (x == 't') {
			int f = 1; for (int q = 0; q < k; q++) f *= s.n[q];
			Here n = h; int at = stopof(m, k); n.m = m + ((at + 1) % s.n[k] - at) * f;
			size_t was = out.size(); fall(r, c, n, '*', false, out);        // the floor may go from under him
			for (; was < out.size(); was++) out[was].noisy = 1;
		}
		if (x == '<' && !(h.w >> rec[r][c] & 1) && sp[m][r][c] == k) out.push_back({id(r, c, m, h.w | 1 << rec[r][c]), 'w', 0});
	}
	int best(bool wide, string *way = nullptr, vector<int> *seen = nullptr, vector<int> *through = nullptr) const {
		vector<int> cost(size(), INT_MAX), from; string by;
		if (way) from.assign(size(), -1), by.assign(size(), ' ');
		int goal = (1 << s.L) - 1, got = -1;
		vector<vector<int>> q(1); vector<To> out;
		cost[id(0, 0, 0, 0)] = 0; q[0].push_back(id(0, 0, 0, 0));
		for (size_t k = 0; k < q.size(); k++) for (size_t i = 0; i < q[k].size(); i++) {
			int a = q[k][i];
			if (cost[a] != (int)k) continue;
			if (seen) seen->push_back(a);
			if ((a & goal) == goal) { if (got < 0) { got = a; if (!seen) goto done; } continue; }
			go(a, wide, out);
			for (auto &o : out) {
				size_t n = k + 1 + o.noisy * 200;
				if ((int)n < cost[o.s]) {
					cost[o.s] = n; if (way) from[o.s] = a, by[o.s] = o.m;
					if (q.size() <= n) q.resize(n + 1);
					q[n].push_back(o.s);
				}
			}
		}
	done:
		if (got < 0) return -1;
		if (way) { for (int a = got; from[a] >= 0; a = from[a]) { *way += by[a]; if (through) through->push_back(a); } reverse(way->begin(), way->end()); }
		return cost[got];
	}
	int dead() const {
		vector<int> all; best(true, nullptr, &all);
		int goal = (1 << s.L) - 1, left = 0;
		vector<char> ok(size(), 0); vector<vector<int>> back(size()); vector<int> q; vector<To> out;
		for (int a : all) {
			if ((a & goal) == goal) { ok[a] = 1; q.push_back(a); continue; }
			go(a, false, out);
			for (auto &o : out) back[o.s].push_back(a);
		}
		for (size_t i = 0; i < q.size(); i++) for (int b : back[q[i]]) if (!ok[b]) ok[b] = 1, q.push_back(b);
		for (int a : all) left += !ok[a];
		return left;
	}
};
// every lamp turned, from many places; glass walked on; not the same crank three times running
int DARK = 0;                      // whether the hall is to have dark glass
double worth(const Hall &s) {
	Play p(s); string way; vector<int> st; if (p.best(false, &way, nullptr, &st) < 0) return 0;
	reverse(st.begin(), st.end());
	set<int> tabs, lamps, glass, dark; int again = 0, last = -1, run = 0, at = 0;
	for (size_t i = 0; i < st.size(); i++) {
		if (way[i] == '*') { run = last == at ? run + 1 : 0; again += run > 0; last = at; tabs.insert(at); lamps.insert(s.arg[at / s.C][at % s.C]); }
		at = (st[i] >> s.L) / p.nm;
		if (s.fl[at / s.C][at % s.C] != '#') glass.insert(at);
		if (s.fl[at / s.C][at % s.C] == 'o') dark.insert(at);
	}
	return 5.0 * tabs.size() + 6.0 * lamps.size() + 2.0 * min<int>(glass.size(), 9) - 5.0 * again + (DARK ? 6.0 * min<int>(dark.size(), 4) : 0);
}
bool sound(const Hall &s) {
	int n = 0;
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) {
		char i = s.it[r][c];
		n += i == '<';
		if (r == 0 && s.fl[r][c] != '#') return false;
		if ((i == '^' || i == 't') && s.fl[r][c] != '#') return false;
		if (i == '^' && (r == R - 1 || s.fl[r + 1][c] == '.' || s.it[r + 1][c] == '^')) return false;
		if (s.wall[r][c] && (c + 1 >= s.C || (r + 1 < R && s.fl[r + 1][c] != '#'))) return false;
	}
	for (int k = 0; k < s.K; k++) for (int j = 0; j < s.n[k]; j++) if (s.stop[k][j] < 0 || s.stop[k][j] + s.wide[k] > s.C) return false;
	return n == s.L && s.it[0][0] == ' ';
}
void print(const Hall &s) {
	printf("grid %d\n", s.C);
	for (int k = 0; k < s.K; k++) { printf("lamp %d %d", s.hue[k], s.wide[k]); for (int j = 0; j < s.n[k]; j++) printf(" %d", s.stop[k][j]); printf("\n"); }
	for (int r = R - 1; r >= 0; r--) { printf("row "); for (int c = 0; c < s.C; c++) putchar(s.fl[r][c]); printf("\n"); }
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) {
		if (s.wall[r][c]) printf("pane %d %d %d\n", r, c, s.wall[r][c]);
		char i = s.it[r][c];
		if (i != ' ') printf("%s %d %d %d\n", i == '^' ? "step" : i == 't' ? "crank" : "record", r, c, i == '^' ? 0 : s.arg[r][c]);
	}
}
void report(const Hall &s) {
	Play p(s); string way; int a = p.best(false, &way), b = p.best(true);
	printf("# sure %d turns %d moves | wide %d turns %d moves | shut in %d\n# way %s\n", a / 200, a % 200, b / 200, b % 200, p.dead(), way.c_str());
	vector<int> all; p.best(false, nullptr, &all); set<int> top;      // where a hidden page can hang: he can come to stand there
	for (int x : all) { int at = (x >> s.L) / p.nm; if (at >= 2 * s.C) top.insert(at - 2 * s.C); }
	printf("# stands on the highest boards at"); for (int c : top) printf(" %d", c); printf("\n");
}
void bare(Hall &s) { memset(s.wall, 0, sizeof s.wall); memset(s.it, ' ', sizeof s.it); memset(s.arg, 0, sizeof s.arg); memset(s.fl, '.', sizeof s.fl); }
int main(int n, char **v) {
	if (n > 1 && string(v[1]) == "check") {
		Hall s; bare(s); s.K = s.L = 0; string l, k; int row = R - 1;
		while (getline(cin, l)) {
			istringstream i(l); if (!(i >> k) || k[0] == '#') continue;
			if (k == "grid") i >> s.C;
			else if (k == "lamp") { int q = s.K++; i >> s.hue[q] >> s.wide[q]; s.n[q] = 0; while (i >> s.stop[q][s.n[q]]) s.n[q]++; }
			else if (k == "row") { string x; i >> x; for (int c = 0; c < s.C; c++) s.fl[row][c] = x[c]; row--; }
			else { int r, c, x; i >> r >> c >> x; if (k == "pane") s.wall[r][c] = x; else { s.it[r][c] = k == "step" ? '^' : k == "crank" ? 't' : '<'; s.arg[r][c] = x; s.L += k == "record"; } }
		}
		if (!sound(s)) puts("# not sound");
		report(s); return 0;
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]);
	int C = atoi(v[3]), K = atoi(v[4]), nt = atoi(v[5]), L = atoi(v[6]), nd = atoi(v[7]), mixed = atoi(v[8]), cap = atoi(v[9]); DARK = n > 10;
	auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	Hall top; bare(top); top.C = C; top.K = 0; top.L = 0; double tops = -1;
	auto colour = [&]() { int c = 1 << rnd(min(K, 3)); if (mixed && rnd(100) < mixed) c |= 1 << rnd(min(K, 3)); if (mixed > 40 && rnd(6) == 0) c = 7; return c; };
	auto pane = [&]() { return DARK && rnd(3) == 0 ? 'o' : char(96 + colour()); };
	auto place = [&](Hall &s, char k, int arg) { for (int i = 0; i < 40; i++) { int r = rnd(R), c = 1 + rnd(C - 1); if (s.it[r][c] != ' ' || (k == '^' && r == R - 1)) continue; s.it[r][c] = k; if (k != '<' || s.fl[r][c] == '.') s.fl[r][c] = '#'; if (k == '^' && s.fl[r + 1][c] == '.') s.fl[r + 1][c] = '#'; s.arg[r][c] = arg; return; } };
	auto lamp = [&](Hall &s, int k) { s.hue[k] = 1 << k % 3; s.wide[k] = 2 + rnd(4); s.n[k] = 2 + rnd(3); for (int j = 0; j < 4; j++) s.stop[k][j] = rnd(C - s.wide[k] + 1); };
	auto score = [&](const Hall &s) -> double {
		if (!sound(s)) return -1;
		for (int k = 0; k < K; k++) for (int j = 1; j < s.n[k]; j++) for (int i = 0; i < j; i++) if (abs(s.stop[k][i] - s.stop[k][j]) < 2) return -1;
		Play p(s); int a = p.best(true);
		if (a < 0) return -1;
		int f = a / 200, b = p.best(false);
		if (f == 0) return 0.1;
		double x = min(f, cap) * 10 + min(a % 200, 60) * 0.1 - max(0, f - cap) * 10;
		if (b < 0) return x * 0.3;
		if (b / 200 != f) return x * 0.5;
		x = max(1.0, x + worth(s));
		return x > tops - 25 && p.dead() ? x * 0.7 : x;
	};
	while (gone() < secs) {
		Hall s; s.C = C; s.K = K; s.L = L; bare(s);
		for (int k = 0; k < K; k++) lamp(s, k);
		for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) { int q = rnd(10); s.fl[r][c] = r == 0 || q < 3 ? '#' : q < 7 ? '.' : pane(); }
		for (int i = 0; i < nt; i++) place(s, 't', i % K);
		for (int i = 0; i < 3; i++) place(s, '^', 0);
		for (int l = 0; l < L; l++) place(s, '<', colour());
		for (int i = 0; i < nd; i++) { int r = rnd(R), c = 1 + rnd(C - 2); s.wall[r][c] = colour(); if (r + 1 < R) s.fl[r + 1][c] = '#'; }
		double now = score(s); int still = 0;
		while (still < 2500 && gone() < secs) {
			Hall q = s;
			for (int m = 1 + rnd(3); m--;) {
				int r = rnd(R), c = rnd(C);
				auto pick = [&](auto ok) { int a = -1, k = 0; for (int i = 0; i < R * MC; i++) if (i % MC < C && ok(i / MC, i % MC) && rnd(++k) == 0) a = i; return a; };
				switch (rnd(7)) {
				case 0: case 1: if (r) { int z = rnd(10); q.fl[r][c] = z < 3 ? '#' : z < 6 ? '.' : pane(); } break;
				case 2: { int a = pick([&](int r, int c) { return q.wall[r][c] != 0; }); if (a >= 0) q.wall[a / MC][a % MC] = 0; int x = 1 + rnd(C - 2); if (nd) { q.wall[r][x] = colour(); if (r + 1 < R) q.fl[r + 1][x] = '#'; } break; }
				case 3: case 4: { int a = pick([&](int r, int c) { return q.it[r][c] != ' '; }); if (a < 0) break; char w = q.it[a / MC][a % MC]; int g = q.arg[a / MC][a % MC]; q.it[a / MC][a % MC] = ' '; place(q, w, w == '<' && rnd(3) == 0 ? colour() : g); break; }
				case 5: { int k = rnd(K); if (rnd(3) == 0) lamp(q, k); else if (rnd(3) == 0) q.n[k] = 2 + rnd(3); else q.stop[k][rnd(4)] = rnd(C - q.wide[k] + 1); break; }
				case 6: if (q.it[r][c] == 't') q.arg[r][c] = rnd(K); break;
				}
			}
			double e = score(q);
			if (e >= now || rnd(400) == 0) { if (e > now + 0.01) still = 0; s = q; now = e; } still++;
			if (now > tops) tops = now, top = s;
		}
	}
	int want = Play(top).best(true) / 200; double worthy = worth(top);
	auto fine = [&](const Hall &q) { if (!sound(q)) return false; Play p(q); int a = p.best(true), b = p.best(false); return a >= 0 && b >= 0 && a / 200 == want && b / 200 == want && worth(q) >= worthy - 0.1 && p.dead() == 0; };
	if (fine(top)) for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) {
		Hall q = top;
		if (q.wall[r][c]) { q.wall[r][c] = 0; if (fine(q)) top = q; q = top; }
		if (q.it[r][c] == '^' || q.it[r][c] == 't') { q.it[r][c] = ' '; if (fine(q)) top = q; q = top; }
		if (r && q.fl[r][c] != '.') { q.fl[r][c] = '.'; if (fine(q)) top = q; q = top; }
	}
	report(top); print(top);
}
