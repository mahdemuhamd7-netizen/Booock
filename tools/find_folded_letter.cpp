// Finds the sheets of book 9 (docs/BOOK9_LAST_LETTER.md): a letter as tall as a wall, with boards to stand on, that
// folds. A pleat hides the columns between its creases, so what was far apart meets. Two pleats that share a column
// cannot both be shut: shutting one opens the other. A line of the letter torn in two is read where its halves meet.
// Wet ink inside a pleat prints itself on the other half of it the first time it is shut.
// g++ -O2 -std=c++17 -o find tools/find_folded_letter.cpp
// find SEED SECONDS COLS PLEATS TABS LINES WALLS WETS MOST_FOLDS      prints the best sheet found
// find check < sheet
// As in find_sleeping_street.cpp there are two sets of moves, "sure" and "wide", and a sheet is good when both need
// as many folds, and no state the wide ones reach is without a sure way out.
#include <bits/stdc++.h>
using namespace std;
const int R = 3, MC = 16, MK = 5, ML = 4;
mt19937 rng;
int rnd(int n) { return rng() % n; }
struct Sheet {
	int C = 14, K = 2, L = 1;
	char fl[R][MC];                 // '#' board, '.' none, '~' a board of wet ink
	bool wall[R][MC];               // at the right edge of the column
	char it[R][MC];                 // ' ', '^' step, 't' tab, '<' left half, '>' right half
	int arg[R][MC];                 // the tab's pleat, the half's line
	int a[MK], b[MK];               // the pleat hides columns a to b-1
};
struct Play {
	const Sheet &s;
	int C, nm, np;
	vector<vector<int>> V, at;      // by folding: the columns left, and where each is
	Play(const Sheet &q) : s(q), C(q.C), nm(1 << q.K), np(1 << q.K) {
		V.resize(nm); at.assign(nm, vector<int>(C, -1));
		for (int m = 0; m < nm; m++) for (int c = 0; c < C; c++) {
			bool in = false;
			for (int k = 0; k < s.K; k++) in |= (m >> k & 1) && c >= s.a[k] && c < s.b[k];
			if (!in) at[m][c] = V[m].size(), V[m].push_back(c);
		}
	}
	int size() const { return ((R * C) << s.L) * nm * np; }
	int id(int r, int c, int m, int p, int w) const { return (((r * C + c) * nm + m) * np + p) << s.L | w; }
	bool floor(int r, int c, int p) const {
		if (s.fl[r][c] != '.') return true;
		for (int k = 0; k < s.K; k++) if ((p >> k & 1) && c >= s.a[k] && c < s.b[k] && s.fl[r][s.a[k] + s.b[k] - 1 - c] == '~') return true;
		return false;
	}
	struct To { int s; char m; int noisy; };
	struct Here { int m, p, w; };
	// i is a place in the folded sheet
	bool shut(int r, int i, int j, int m) const { int x = min(i, j); return x < 0 || x + 1 >= (int)V[m].size() || s.wall[r][V[m][x]]; }
	bool fl(int r, int i, const Here &h) const { return floor(r, V[h.m][i], h.p); }
	void land(int r, int i, const Here &h, char mv, vector<To> &out) const { out.push_back({id(r, V[h.m][i], h.m, h.p, h.w), mv, 0}); }
	void fall(int r, int i, const Here &h, char mv, bool wide, vector<To> &out) const {
		if (r < 0) return;
		if (fl(r, i, h)) land(r, i, h, mv, out); else fall(r - 1, i, h, mv, wide, out);
		if (wide) for (int d : {-1, 1}) if (!shut(r, i, i + d, h.m)) { if (fl(r, i + d, h)) land(r, i + d, h, mv, out); else if (r) fall(r - 1, i + d, h, mv, false, out); }
	}
	void go(int st, bool wide, vector<To> &out) const {
		out.clear();
		Here h; h.w = st & ((1 << s.L) - 1); st >>= s.L; h.p = st % np; st /= np; h.m = st % nm; st /= nm;
		int c = st % C, r = st / C, i = at[h.m][c], m = h.m;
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
		if (step) land(r + 1, i, h, 'u', out);
		char x = s.it[r][c]; int k = s.arg[r][c];
		if (x == 't' && !(c >= s.a[k] && c < s.b[k])) {
			int n = m ^ 1 << k, p = h.p;
			if (n >> k & 1) { for (int q = 0; q < s.K; q++) if (q != k && s.a[q] < s.b[k] && s.a[k] < s.b[q]) n &= ~(1 << q); if (wet(k)) p |= 1 << k; }
			if (at[n][c] >= 0) out.push_back({id(r, c, n, p, h.w), '*', 1});
		}
		if (x == '<' && !(h.w >> k & 1) && i + 1 < (int)V[m].size() && s.it[r][V[m][i + 1]] == '>' && s.arg[r][V[m][i + 1]] == k) out.push_back({id(r, c, m, h.p, h.w | 1 << k), 'w', 0});
	}
	bool wet(int k) const { for (int r = 0; r < R; r++) for (int c = s.a[k]; c < s.b[k]; c++) if (s.fl[r][c] == '~') return true; return false; }
	int best(bool wide, string *way = nullptr, vector<int> *seen = nullptr, vector<int> *through = nullptr) const {
		vector<int> cost(size(), INT_MAX), from; string by;
		if (way) from.assign(size(), -1), by.assign(size(), ' ');
		int goal = (1 << s.L) - 1, got = -1;
		vector<vector<int>> q(1); vector<To> out;
		cost[id(0, 0, 0, 0, 0)] = 0; q[0].push_back(id(0, 0, 0, 0, 0));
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
// pleats of every kind, tabs far apart; not the same tab twice running
double worth(const Sheet &s) {
	Play p(s); string way; vector<int> st; if (p.best(false, &way, nullptr, &st) < 0) return 0;
	reverse(st.begin(), st.end());
	set<int> tabs, pleats, high; int again = 0, last = -1, at = 0;
	for (size_t i = 0; i < st.size(); i++) {
		if (way[i] == '*') { again += last == at; last = at; tabs.insert(at); pleats.insert(s.arg[at / s.C][at % s.C]); }
		at = (st[i] >> s.L) / p.np / p.nm;
		if (at >= s.C) high.insert(at);
	}
	return 5.0 * tabs.size() + 5.0 * pleats.size() + 1.0 * min<int>(high.size(), 14) - 12.0 * again;
}
bool sound(const Sheet &s) {
	int left[ML] = {}, right[ML] = {};
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) {
		char i = s.it[r][c];
		if (i != ' ' && s.fl[r][c] != '#') return false;
		if (i == '^' && (r == R - 1 || s.fl[r + 1][c] != '#' || s.it[r + 1][c] == '^')) return false;
		if (s.fl[r][c] == '~' && r == 0) return false;
		if (s.wall[r][c] && (c + 1 >= s.C || (r + 1 < R && s.fl[r + 1][c] != '#'))) return false;      // its top is under his feet, or it would be a step
		if (i == '<') { left[s.arg[r][c]]++; if (c + 1 < s.C && s.it[r][c + 1] == '>' && s.arg[r][c + 1] == s.arg[r][c]) return false; if (s.wall[r][c]) return false; }
		if (i == '>') right[s.arg[r][c]]++;
	}
	for (int l = 0; l < s.L; l++) if (left[l] != 1 || right[l] != 1) return false;
	for (int k = 0; k < s.K; k++) if (s.a[k] < 1 || s.b[k] >= s.C || s.b[k] - s.a[k] < 2 || s.b[k] - s.a[k] > 6 || (s.b[k] - s.a[k]) % 2) return false;
	for (int k = 0; k < s.K; k++) for (int j = 0; j < k; j++) if (s.a[k] == s.a[j] || s.b[k] == s.b[j] || s.a[k] == s.b[j] || s.b[k] == s.a[j]) return false;
	return s.it[0][0] == ' ';
}
void print(const Sheet &s) {
	printf("grid %d\n", s.C);
	for (int k = 0; k < s.K; k++) printf("pleat %d %d\n", s.a[k], s.b[k]);
	for (int r = R - 1; r >= 0; r--) { printf("row "); for (int c = 0; c < s.C; c++) putchar(s.fl[r][c]); printf("\n"); }
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) {
		if (s.wall[r][c]) printf("wall %d %d 0\n", r, c);
		char i = s.it[r][c];
		if (i != ' ') printf("%s %d %d %d\n", i == '^' ? "step" : i == 't' ? "tab" : i == '<' ? "left" : "right", r, c, i == '^' ? 0 : s.arg[r][c]);
	}
}
void report(const Sheet &s) {
	Play p(s); string way; int a = p.best(false, &way), b = p.best(true);
	printf("# sure %d folds %d moves | wide %d folds %d moves | shut in %d\n# way %s\n", a / 200, a % 200, b / 200, b % 200, p.dead(), way.c_str());
	vector<int> all; p.best(false, nullptr, &all); set<int> top;      // where a hidden page can hang: he can come to stand there
	for (int x : all) { int at = (x >> s.L) / p.np / p.nm; if (at >= 2 * s.C) top.insert(at - 2 * s.C); }
	printf("# stands on the highest boards at"); for (int c : top) printf(" %d", c); printf("\n");
}
void bare(Sheet &s) { memset(s.wall, 0, sizeof s.wall); memset(s.it, ' ', sizeof s.it); memset(s.arg, 0, sizeof s.arg); memset(s.fl, '.', sizeof s.fl); }
int main(int n, char **v) {
	if (n > 1 && string(v[1]) == "check") {
		Sheet s; bare(s); s.K = s.L = 0; string l, k; int row = R - 1;
		while (getline(cin, l)) {
			istringstream i(l); if (!(i >> k) || k[0] == '#') continue;
			if (k == "grid") i >> s.C; else if (k == "pleat") i >> s.a[s.K] >> s.b[s.K], s.K++;
			else if (k == "row") { string x; i >> x; for (int c = 0; c < s.C; c++) s.fl[row][c] = x[c]; row--; }
			else { int r, c, x; i >> r >> c >> x; if (k == "wall") s.wall[r][c] = true; else { s.it[r][c] = k == "step" ? '^' : k == "tab" ? 't' : k == "left" ? '<' : '>'; s.arg[r][c] = x; if (k == "left") s.L++; } }
		}
		if (!sound(s)) puts("# not sound");
		report(s); return 0;
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]);
	int C = atoi(v[3]), K = atoi(v[4]), nt = atoi(v[5]), L = atoi(v[6]), nd = atoi(v[7]), nwet = atoi(v[8]), cap = atoi(v[9]);
	auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	Sheet top; double tops = -1;
	auto place = [&](Sheet &s, char k, int arg, int row) { for (int i = 0; i < 40; i++) { int r = row >= 0 ? row : rnd(R), c = 1 + rnd(C - 1); if (s.it[r][c] != ' ' || (k == '^' && r == R - 1)) continue; s.it[r][c] = k; s.fl[r][c] = '#'; if (k == '^') s.fl[r + 1][c] = '#'; s.arg[r][c] = arg; return; } };
	auto line = [&](Sheet &s, int l) { int r = rnd(R); place(s, '<', l, r); place(s, '>', l, r); };
	auto crease = [&](Sheet &s, int k) { s.a[k] = 1 + rnd(C - 3); s.b[k] = s.a[k] + 2 * (1 + rnd(3)); };
	auto score = [&](const Sheet &s) -> double {
		if (!sound(s)) return -1;
		Play p(s); int a = p.best(true);
		if (a < 0) return -1;
		int f = a / 200, b = p.best(false);
		if (f == 0) return 0.1;
		double x = min(f, cap) * 10 + min(a % 200, 60) * 0.1 - max(0, f - cap) * 10;
		if (b < 0) return x * 0.3;
		if (b / 200 != f) return x * 0.5;
		x = max(1.0, x + worth(s));
		if (nwet) { Sheet q = s; for (auto &r : q.fl) for (char &c : r) if (c == '~') c = '#'; int z = Play(q).best(true); x += z != a ? 12 : 0; }
		return x > tops - 25 && p.dead() ? x * 0.7 : x;
	};
	while (gone() < secs) {
		Sheet s; s.C = C; s.K = K; s.L = L; bare(s);
		for (int k = 0; k < K; k++) crease(s, k);
		for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) s.fl[r][c] = r == 0 || rnd(10) < 5 ? '#' : '.';
		for (int i = 0; i < nt; i++) place(s, 't', i % K, -1);
		for (int i = 0; i < 3; i++) place(s, '^', 0, -1);
		for (int l = 0; l < L; l++) line(s, l);
		for (int i = 0; i < nd; i++) { int r = rnd(R), c = 1 + rnd(C - 2); s.wall[r][c] = true; if (r + 1 < R) s.fl[r + 1][c] = '#'; }
		for (int i = 0; i < nwet; i++) { int r = 1 + rnd(R - 1), k = rnd(K), c = s.a[k] + rnd(s.b[k] - s.a[k]); if (c < C && s.it[r][c] == ' ') s.fl[r][c] = '~'; }
		double now = score(s); int still = 0;
		while (still < 2500 && gone() < secs) {
			Sheet q = s;
			for (int m = 1 + rnd(3); m--;) {
				int r = rnd(R), c = rnd(C);
				auto pick = [&](auto ok) { int a = -1, k = 0; for (int i = 0; i < R * MC; i++) if (i % MC < C && ok(i / MC, i % MC) && rnd(++k) == 0) a = i; return a; };
				switch (rnd(7)) {
				case 0: case 1: if (r && q.it[r][c] == ' ') q.fl[r][c] = nwet && rnd(6) == 0 ? '~' : rnd(2) ? '.' : '#'; break;
				case 2: { int a = pick([&](int r, int c) { return q.wall[r][c]; }); if (a >= 0) q.wall[a / MC][a % MC] = false; int x = 1 + rnd(C - 2); if (nd) { q.wall[r][x] = true; if (r + 1 < R) q.fl[r + 1][x] = '#'; } break; }
				case 3: case 4: { int a = pick([&](int r, int c) { return q.it[r][c] != ' '; }); if (a < 0) break; int R_ = a / MC, C_ = a % MC; char w = q.it[R_][C_]; int g = q.arg[R_][C_]; q.it[R_][C_] = ' ';
					if (w == '<' || w == '>') { if (rnd(3)) place(q, w, g, R_); else { for (int x = 0; x < C; x++) for (int y = 0; y < R; y++) if ((q.it[y][x] == '<' || q.it[y][x] == '>') && q.arg[y][x] == g) q.it[y][x] = ' '; line(q, g); } } else place(q, w, g, -1); break; }
				case 5: { int k = rnd(K); if (rnd(2)) crease(q, k); else { int d = rnd(2) ? 1 : -1; q.a[k] += d; q.b[k] += d; } break; }
				case 6: if (q.it[r][c] == 't') q.arg[r][c] = rnd(K); break;
				}
			}
			double e = score(q);
			if (e >= now || rnd(400) == 0) { if (e > now + 0.01) still = 0; s = q; now = e; } still++;
			if (now > tops) tops = now, top = s;
		}
	}
	int want = Play(top).best(true) / 200; double worthy = worth(top);
	auto fine = [&](const Sheet &q) { if (!sound(q)) return false; Play p(q); int a = p.best(true), b = p.best(false); return a >= 0 && b >= 0 && a / 200 == want && b / 200 == want && worth(q) >= worthy - 0.1 && p.dead() == 0; };
	if (fine(top)) for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) {
		Sheet q = top;
		if (q.wall[r][c]) { q.wall[r][c] = false; if (fine(q)) top = q; q = top; }
		if (q.it[r][c] == '^' || q.it[r][c] == 't') { q.it[r][c] = ' '; if (fine(q)) top = q; q = top; }
		if (r && q.fl[r][c] != '.') { q.fl[r][c] = '.'; if (fine(q)) top = q; q = top; }
		if (q.fl[r][c] == '~') { q.fl[r][c] = '#'; if (fine(q)) top = q; }
	}
	report(top); print(top);
}
