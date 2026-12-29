// Finds the workshops of book 11 (docs/BOOK11_MECHANICAL_CITY.md). One toothed bar runs over a workshop and every
// machine hangs from it by a gear: a lift, that is the floor of its column at the row where it stands, or a shutter,
// that bars its own edge at the row where it stands. A handle slides the bar one tooth to its side, and each machine
// that is engaged goes one row up or down, by its gear. If only one of them is at its end the bar jams and nothing
// moves at all. A lift on a ring (way 2 and 3) has no end: from the top it comes to the bottom. A clutch takes one machine off the bar or puts it back. A lift can carry a handle or a clutch.
// g++ -O2 -std=c++17 -o find tools/find_geared_shop.cpp
// find SEED SECONDS COLS LIFTS SHUTTERS HANDLES CLUTCHES NOTES MOST_PULLS [RINGS]      prints the best workshop found
// find check < workshop
// As in find_sleeping_street.cpp there are two sets of moves, "sure" and "wide", and a workshop is good when both
// need as many pulls, and no state the wide ones reach is without a sure way out.
#include <bits/stdc++.h>
using namespace std;
const int R = 3, MC = 16, MK = 5, ML = 4;
mt19937 rng;
int rnd(int n) { return rng() % n; }
struct Shop {
	int C = 13, K = 2, L = 1;
	char fl[R][MC];                 // '#' a grating, '.' none
	char it[R][MC];                 // ' ', '^' step, 'h' handle, 'c' clutch, '<' note
	int arg[R][MC];                 // the handle's way (0 left, 1 right), the clutch's machine
	int shut[MK], col[MK], way[MK], at[MK], on[MK], ownarg[MK]; char own[MK];
};
struct Play {
	const Shop &s;
	int C, nm = 1, start = 0;
	vector<array<char, 2 * MK>> cfg;               // by state of the machines: where each stands, and is it engaged
	vector<array<array<char, MC>, R>> on, bar;
	int nr = 0, rec[R][MC], lift[MC];
	int code(const array<char, 2 * MK> &a) const { int m = 0; for (int k = s.K; k--;) m = m * 6 + a[k] * 2 + a[MK + k]; return m; }
	Play(const Shop &q) : s(q), C(q.C) {
		for (int k = 0; k < s.K; k++) nm *= 6;
		for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) rec[r][c] = s.it[r][c] == '<' ? nr++ : -1;
		fill(lift, lift + MC, -1);
		for (int k = 0; k < s.K; k++) if (!s.shut[k]) lift[s.col[k]] = k;
		cfg.resize(nm); on.resize(nm); bar.resize(nm);
		for (int m = 0; m < nm; m++) {
			int x = m; for (int k = 0; k < s.K; k++) cfg[m][MK + k] = x % 2, cfg[m][k] = x / 2 % 3, x /= 6;
			for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) on[m][r][c] = r == 0 || s.fl[r][c] == '#', bar[m][r][c] = 0;
			for (int k = 0; k < s.K; k++) (s.shut[k] ? bar : on)[m][(int)cfg[m][k]][s.col[k]] = 1;
		}
		array<char, 2 * MK> a{}; for (int k = 0; k < s.K; k++) a[k] = s.at[k], a[MK + k] = s.on[k];
		start = code(a);
	}
	int slide(int m, int side) const {             // the bar one tooth to a side; jammed, it stays
		auto a = cfg[m]; bool any = false;
		for (int k = 0; k < s.K; k++) if (a[MK + k]) { a[k] += side == (s.way[k] & 1) ? 1 : -1; any = true; if (s.way[k] > 1) a[k] = (a[k] + R) % R; if (a[k] < 0 || a[k] >= R) return m; }
		return any ? code(a) : m;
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
		char x = s.it[r][c]; int k = s.arg[r][c], l = lift[c];
		bool aboard = l >= 0 && cfg[m][l] == r && fl(r, c, h);
		if (aboard && s.own[l] != ' ') x = s.own[l], k = s.ownarg[l];
		if (x == 'h' || x == 'c') {
			Here n = h;
			if (x == 'h') n.m = slide(m, k); else { auto a = cfg[m]; a[MK + k] ^= 1; n.m = code(a); }
			if (n.m != m) out.push_back({id(aboard ? cfg[n.m][l] : r, c, n.m, n.w), '*', 1});
		}
		if (x == '<' && !(h.w >> rec[r][c] & 1)) out.push_back({id(r, c, m, h.w | 1 << rec[r][c]), 'w', 0});
	}
	int best(bool wide, string *way = nullptr, vector<int> *seen = nullptr, vector<int> *through = nullptr) const {
		vector<int> cost(size(), INT_MAX), from; string by;
		if (way) from.assign(size(), -1), by.assign(size(), ' ');
		int goal = (1 << s.L) - 1, got = -1;
		vector<vector<int>> q(1); vector<To> out;
		cost[id(0, 0, start, 0)] = 0; q[0].push_back(id(0, 0, start, 0));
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
// every machine moved, ridden or passed; clutches used; not the same handle three times running
double worth(const Shop &s) {
	Play p(s); string way; vector<int> st; if (p.best(false, &way, nullptr, &st) < 0) return 0;
	reverse(st.begin(), st.end()); st.push_back(p.id(0, 0, p.start, 0));
	set<int> from, lifts; int again = 0, last = -1, run = 0, moved = 0, thrown = 0, rides = 0;
	st.pop_back();
	for (size_t i = 0; i < st.size(); i++) {
		int m = (st[i] >> s.L) % p.nm, at = (st[i] >> s.L) / p.nm, l = p.lift[at % s.C];
		bool aboard = l >= 0 && p.cfg[m][l] == at / s.C && at / s.C;
		if (aboard) lifts.insert(l);
		if (way[i] == '*' && i + 1 < st.size()) {
			int k = l >= 0 && p.cfg[m][l] == at / s.C ? 100 + l : at;
			run = last == k ? run + 1 : 0; again += run > 1; last = k; from.insert(k); rides += k >= 100;
			int o = (st[i + 1] >> s.L) % p.nm;
			for (int q = 0; q < s.K; q++) { if (p.cfg[m][q] != p.cfg[o][q]) moved |= 1 << q; if (p.cfg[m][MK + q] != p.cfg[o][MK + q]) thrown |= 1 << q; }
		}
	}
	return 5.0 * from.size() + 7.0 * __builtin_popcount(moved) + 4.0 * __builtin_popcount(thrown) + 6.0 * lifts.size() + 2.0 * min(rides, 4) - 6.0 * again;
}
bool sound(const Shop &s) {
	int n = 0; bool shaft[MC] = {}, edge[MC] = {};
	for (int k = 0; k < s.K; k++) {
		bool *u = s.shut[k] ? edge : shaft;
		if (s.col[k] < 1 || s.col[k] >= s.C - 1 || u[s.col[k]]) return false;
		u[s.col[k]] = true;
		if (!s.shut[k]) for (int r = 0; r < R; r++) if (s.it[r][s.col[k]] != ' ' || (r && s.fl[r][s.col[k]] != '.')) return false;
	}
	for (int c = 0; c + 1 < s.C; c++) if (shaft[c] && shaft[c + 1]) return false;
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) {
		char i = s.it[r][c];
		n += i == '<';
		if (i != ' ' && r && s.fl[r][c] != '#') return false;
		if (i == '^' && (r == R - 1 || s.fl[r + 1][c] == '.' || s.it[r + 1][c] == '^')) return false;
	}
	return n == s.L && s.it[0][0] == ' ';
}
void print(const Shop &s) {
	printf("grid %d\n", s.C);
	for (int k = 0; k < s.K; k++) printf("%s %d %d %d %d %s %d\n", s.shut[k] ? "shutter" : "lift", s.col[k], s.way[k], s.at[k], s.on[k], s.own[k] == 'h' ? "handle" : s.own[k] == 'c' ? "clutch" : "none", s.own[k] == ' ' ? 0 : s.ownarg[k]);
	for (int r = R - 1; r >= 0; r--) { printf("row "); for (int c = 0; c < s.C; c++) putchar(s.fl[r][c]); printf("\n"); }
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) { char i = s.it[r][c]; if (i != ' ') printf("%s %d %d %d\n", i == '^' ? "step" : i == 'h' ? "handle" : i == 'c' ? "clutch" : "note", r, c, i == 'h' || i == 'c' ? s.arg[r][c] : 0); }
}
void report(const Shop &s) {
	Play p(s); string way; int a = p.best(false, &way), b = p.best(true);
	printf("# sure %d pulls %d moves | wide %d pulls %d moves | shut in %d\n# way %s\n", a / 200, a % 200, b / 200, b % 200, p.dead(), way.c_str());
	vector<int> all; p.best(false, nullptr, &all); set<int> top;      // where a hidden page can hang: he can come to stand there
	for (int x : all) { int at = (x >> s.L) / p.nm; if (at >= 2 * s.C) top.insert(at - 2 * s.C); }
	printf("# stands on the highest boards at"); for (int c : top) printf(" %d", c); printf("\n");
}
void bare(Shop &s) {
	memset(s.it, ' ', sizeof s.it); memset(s.arg, 0, sizeof s.arg); memset(s.fl, '.', sizeof s.fl); memset(s.fl[0], '#', sizeof s.fl[0]);
	memset(s.own, ' ', sizeof s.own); memset(s.ownarg, 0, sizeof s.ownarg); memset(s.shut, 0, sizeof s.shut); memset(s.way, 0, sizeof s.way); memset(s.at, 0, sizeof s.at); memset(s.on, 0, sizeof s.on); memset(s.col, 0, sizeof s.col);
}
int main(int n, char **v) {
	if (n > 1 && string(v[1]) == "check") {
		Shop s; bare(s); s.K = s.L = 0; string l, k; int row = R - 1;
		while (getline(cin, l)) {
			istringstream i(l); if (!(i >> k) || k[0] == '#') continue;
			if (k == "grid") i >> s.C;
			else if (k == "lift" || k == "shutter") { int q = s.K++; string o; s.shut[q] = k == "shutter"; i >> s.col[q] >> s.way[q] >> s.at[q] >> s.on[q] >> o >> s.ownarg[q]; s.own[q] = o == "handle" ? 'h' : o == "clutch" ? 'c' : ' '; }
			else if (k == "row") { string x; i >> x; for (int c = 0; c < s.C; c++) s.fl[row][c] = x[c]; row--; }
			else { int r, c, x; i >> r >> c >> x; s.it[r][c] = k == "step" ? '^' : k == "handle" ? 'h' : k == "clutch" ? 'c' : '<'; s.arg[r][c] = x; s.L += k == "note"; }
		}
		if (!sound(s)) puts("# not sound");
		report(s); return 0;
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]);
	int C = atoi(v[3]), nl = atoi(v[4]), K = nl + atoi(v[5]), nh = atoi(v[6]), nc = atoi(v[7]), L = atoi(v[8]), cap = atoi(v[9]), rings = n > 10 ? atoi(v[10]) : 0;
	auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	Shop top; bare(top); top.C = C; top.K = 0; top.L = 0; double tops = -1;
	auto shaft = [&](const Shop &s, int c) { for (int k = 0; k < s.K; k++) if (!s.shut[k] && s.col[k] == c) return true; return false; };
	auto place = [&](Shop &s, char k, int arg) { for (int i = 0; i < 40; i++) { int r = rnd(R), c = 1 + rnd(C - 1); if (shaft(s, c) || s.it[r][c] != ' ' || (k == '^' && r == R - 1)) continue; s.it[r][c] = k; s.fl[r][c] = '#'; if (k == '^' && s.fl[r + 1][c] == '.') s.fl[r + 1][c] = '#'; s.arg[r][c] = arg; return; } };
	auto machine = [&](Shop &s, int k) {
		for (int i = 0; i < 30; i++) { s.col[k] = 1 + rnd(C - 2); bool ok = true; for (int q = 0; q < s.K; q++) if (q != k && s.shut[q] == s.shut[k] && abs(s.col[q] - s.col[k]) < 2 - s.shut[k]) ok = false; if (ok) break; }
		s.way[k] = rnd(2) | (k < rings ? 2 : 0); s.at[k] = rnd(R); s.on[k] = nc ? rnd(3) > 0 : 1;
		if (!s.shut[k]) for (int r = 0; r < R; r++) { s.it[r][s.col[k]] = ' '; if (r) s.fl[r][s.col[k]] = '.'; }
	};
	auto score = [&](const Shop &s) -> double {
		if (!sound(s)) return -1;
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
		Shop s; bare(s); s.C = C; s.K = K; s.L = L;
		for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) s.fl[r][c] = rnd(10) < 5 ? '#' : '.';
		for (int k = 0; k < K; k++) s.shut[k] = k >= nl, machine(s, k);
		for (int i = 0; i < nh; i++) place(s, 'h', i % 2);
		for (int i = 0; i < nc; i++) place(s, 'c', i % K);
		for (int i = 0; i < 2; i++) place(s, '^', 0);
		for (int l = 0; l < L; l++) place(s, '<', 0);
		double now = score(s); int still = 0;
		while (still < 2500 && gone() < secs) {
			Shop q = s;
			for (int m = 1 + rnd(3); m--;) {
				int r = rnd(R), c = rnd(C);
				auto pick = [&](auto ok) { int a = -1, k = 0; for (int i = 0; i < R * MC; i++) if (i % MC < C && ok(i / MC, i % MC) && rnd(++k) == 0) a = i; return a; };
				switch (rnd(8)) {
				case 0: case 1: if (r && !shaft(q, c)) q.fl[r][c] = q.fl[r][c] == '#' ? '.' : '#'; break;
				case 2: case 3: case 4: { int a = pick([&](int r, int c) { return q.it[r][c] != ' '; }); if (a < 0) break; char w = q.it[a / MC][a % MC]; int g = q.arg[a / MC][a % MC]; q.it[a / MC][a % MC] = ' '; place(q, w, g); break; }
				case 5: { int a = pick([&](int r, int c) { return q.it[r][c] == 'c' || q.it[r][c] == 'h'; }); if (a >= 0) q.arg[a / MC][a % MC] = q.it[a / MC][a % MC] == 'h' ? rnd(2) : rnd(K); break; }
				case 6: { int k = rnd(K); switch (rnd(4)) { case 0: machine(q, k); break; case 1: q.way[k] ^= 1; break; case 2: q.at[k] = rnd(R); break; case 3: if (nc) q.on[k] ^= 1; } break; }
				case 7: if (nl) { int k = rnd(nl); if (q.own[k] != ' ') { char w = q.own[k]; q.own[k] = ' '; place(q, w, q.ownarg[k]); } else { int a = pick([&](int r, int c) { return q.it[r][c] == 'c' || q.it[r][c] == 'h'; }); if (a >= 0) { q.own[k] = q.it[a / MC][a % MC]; q.ownarg[k] = q.arg[a / MC][a % MC]; q.it[a / MC][a % MC] = ' '; } } } break;
				}
			}
			double e = score(q);
			if (e >= now || rnd(400) == 0) { if (e > now + 0.01) still = 0; s = q; now = e; } still++;
			if (now > tops) tops = now, top = s;
		}
	}
	int want = Play(top).best(true) / 200; double worthy = worth(top);
	auto fine = [&](const Shop &q) { if (!sound(q)) return false; Play p(q); int a = p.best(true), b = p.best(false); return a >= 0 && b >= 0 && a / 200 == want && b / 200 == want && worth(q) >= worthy - 0.1 && p.dead() == 0; };
	if (fine(top)) for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) {
		Shop q = top;
		if (strchr("^hc", q.it[r][c])) { q.it[r][c] = ' '; if (fine(q)) top = q; q = top; }
		if (r && q.fl[r][c] != '.') { q.fl[r][c] = '.'; if (fine(q)) top = q; q = top; }
	}
	report(top); print(top);
}
