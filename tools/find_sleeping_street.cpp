// Finds the streets of book 8 (docs/BOOK8_SLEEPING_CITY.md): boards that stand while a house sleeps, shutters that
// open while it is awake, bells and creaking boards that wake it. Every noise shortens the waking of the others.
// g++ -O2 -std=c++17 -o find tools/find_sleeping_street.cpp
// find SEED SECONDS COLS HOUSES BELLS CREAKS HUSHES SHOUTS WINDOWS DOORS MOST_NOISE   prints the best street found
// find check < street                                                 its shortest way, and whether he can be shut in
// Two sets of moves: "wide" is everything he might manage, "sure" is what anybody can. A street is good when even the
// wide ones need as many noises as the sure ones, and no state the wide ones reach is without a sure way out.
#include <bits/stdc++.h>
using namespace std;
const int R = 3, MC = 14, MH = 5;
mt19937 rng;
int rnd(int n) { return rng() % n; }
struct Street {
	int C = 12, H = 2;
	char fl[R][MC];            // '#', '.', or the house whose dream it is
	int door[R][MC];           // between c and c+1: the house, or -1
	char it[R][MC];            // what stands there: ' ', '^', 'o' bell, 'h' hush, 'x' creak, 'w' window
	int arg[R][MC];            // whom it wakes or hushes (bits); a window's house
	int most[MH], shout[MH];
};
struct Play {
	const Street &s;
	int nw = 0, C, H, T = 1, step[MH + 1];
	int win[R][MC];
	Play(const Street &q) : s(q), C(q.C), H(q.H) {
		for (int h = 0; h < H; h++) step[h] = T, T *= s.most[h] + 1;
		memset(win, -1, sizeof win);
		for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) if (s.it[r][c] == 'w') win[r][c] = nw++;
	}
	int size() const { return R * C * T << nw; }
	int id(int r, int c, int t, int w) const { return ((t * R + r) * C + c) << nw | w; }
	int timer(int t, int h) const { return t / step[h] % (s.most[h] + 1); }
	bool floor(int r, int c, int t) const { char f = s.fl[r][c]; return f == '#' || (f != '.' && !timer(t, f - 'a')); }
	bool shut(int r, int a, int b, int t) const { int c = min(a, b); if (c < 0 || c + 1 >= C) return true; int d = s.door[r][c]; return d >= 0 && !timer(t, d); }
	int noise(int t, int set) const {
		int woken = 0, todo = set;
		while (todo) {
			int h = __builtin_ctz(todo); todo &= todo - 1; woken |= 1 << h;
			if (!timer(t, h)) todo |= s.shout[h] & ~woken;
		}
		int n = 0;
		for (int h = 0; h < H; h++) n += step[h] * (woken >> h & 1 ? s.most[h] : max(0, timer(t, h) - 1));
		return n;
	}
	int hush(int t, int set) const { for (int h = 0; h < H; h++) if (set >> h & 1) t -= step[h] * timer(t, h); return t; }
	struct To { int s; char m; int noisy; };
	// he comes down on (r,c): a creaking board there sounds, and may take the board from under him
	void land(int r, int c, int t, int w, char m, int n, bool wide, vector<To> &out, int deep = 0) const {
		if (s.it[r][c] == 'x' && deep < 4) {
			int u = noise(t, s.arg[r][c]);
			if (!floor(r, c, u)) return fall(r - 1, c, u, w, m, n + 1, wide, out, deep + 1);
			t = u; n++;
		}
		out.push_back({id(r, c, t, w), m, n});
	}
	void fall(int r, int c, int t, int w, char m, int n, bool wide, vector<To> &out, int deep = 0) const {
		if (r < 0) return;
		if (floor(r, c, t)) land(r, c, t, w, m, n, wide, out, deep); else fall(r - 1, c, t, w, m, n, wide, out, deep);
		if (wide) for (int d : {-1, 1}) if (!shut(r, c, c + d, t)) { if (floor(r, c + d, t)) land(r, c + d, t, w, m, n, wide, out, deep); else if (r) fall(r - 1, c + d, t, w, m, n, false, out, deep); }
	}
	void go(int st, bool wide, vector<To> &out) const {
		out.clear();
		int w = st & ((1 << nw) - 1); st >>= nw;
		int c = st % C, r = st / C % R, t = st / C / R;
		for (int d : {-1, 1}) {
			char walk = d < 0 ? 'l' : 'r', jump = d < 0 ? 'L' : 'R';
			if (shut(r, c, c + d, t)) goto up;
			if (floor(r, c + d, t)) land(r, c + d, t, w, walk, 0, wide, out); else if (r) fall(r - 1, c + d, t, w, walk, 0, wide, out);
			if (!shut(r, c + d, c + 2 * d, t)) {
				if (floor(r, c + 2 * d, t)) land(r, c + 2 * d, t, w, jump, 0, wide, out); else if (wide && r) fall(r - 1, c + 2 * d, t, w, jump, 0, wide, out);
				if (wide && s.it[r][c] == '^' && !shut(r, c + 2 * d, c + 3 * d, t) && floor(r, c + 3 * d, t)) land(r, c + 3 * d, t, w, jump, 0, wide, out);
			}
		up:
			if (wide && s.it[r][c] == '^' && r + 1 < R && !shut(r + 1, c, c + d, t)) {
				if (floor(r + 1, c + d, t)) land(r + 1, c + d, t, w, 'u', 0, wide, out);
				if (!shut(r + 1, c + d, c + 2 * d, t) && floor(r + 1, c + 2 * d, t)) land(r + 1, c + 2 * d, t, w, 'u', 0, wide, out);
			}
		}
		if (r) fall(r - 1, c, t, w, 'd', 0, wide, out);
		char i = s.it[r][c];
		if (i == '^') land(r + 1, c, t, w, 'u', 0, wide, out);
		if (i == 'x') land(r, c, t, w, 'j', 0, wide, out);
		if (i == 'o' || i == 'h') {
			int u = i == 'o' ? noise(t, s.arg[r][c]) : hush(t, s.arg[r][c]);
			if (floor(r, c, u)) out.push_back({id(r, c, u, w), '*', i == 'o'}); else fall(r - 1, c, u, w, '*', i == 'o', wide, out);
		}
		if (i == 'w' && !(w >> win[r][c] & 1) && !timer(t, s.arg[r][c])) out.push_back({id(r, c, t, w | 1 << win[r][c]), 'w', 0});
	}
	// fewest noises, and among those fewest moves; the way there if it is asked for
	int best(bool wide, string *way = nullptr, vector<int> *seen = nullptr, vector<int> *through = nullptr) const {
		vector<int> cost(size(), INT_MAX), from; string by;
		if (way) from.assign(size(), -1), by.assign(size(), ' ');
		int most = 0, goal = (1 << nw) - 1, got = -1;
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
		(void)most;
		if (got < 0) return -1;
		if (way) { for (int a = got; from[a] >= 0; a = from[a]) { *way += by[a]; if (through) through->push_back(a); } reverse(way->begin(), way->end()); }
		return cost[got];
	}
	int dead() const {                       // states he may come to with no sure way on
		vector<int> all; best(true, nullptr, &all);
		int goal = (1 << nw) - 1, left = 0;
		vector<char> ok(size(), 0);
		vector<vector<int>> back(size());
		vector<int> q; vector<To> out;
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
// what makes a way worth walking: dreams stood on, shutters gone through, bells apart; not the same noise again and again
double worth(const Street &s) {
	Play p(s); string way; vector<int> st; if (p.best(false, &way, nullptr, &st) < 0) return 0;
	reverse(st.begin(), st.end());
	set<int> dreams, doors, rung; int again = 0; char last = 0; int at = 0;
	for (size_t i = 0; i < st.size(); i++) {
		int pos = (st[i] >> p.nw) % (R * s.C), c = pos % s.C, r = pos / s.C, pc = at % s.C;
		if (s.fl[r][c] != '#') dreams.insert(pos);
		if (pos / s.C == at / s.C && abs(c - pc) <= 2) for (int k = min(c, pc); k < max(c, pc); k++) if (s.door[r][k] >= 0) doors.insert(r * 100 + k);
		if (way[i] == '*' || way[i] == 'j') { again += last == way[i]; rung.insert(at); }
		last = way[i]; at = pos;
	}
	return 7.0 * min<int>(dreams.size(), 6) + 5.0 * min<int>(doors.size(), 4) + 4.0 * rung.size() - 14.0 * again;
}
bool sound(const Street &s) {
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) {
		if (s.it[r][c] != ' ' && s.fl[r][c] != '#') return false;
		if (s.it[r][c] == '^' && (r == R - 1 || s.fl[r + 1][c] != '#' || s.it[r + 1][c] == 'x' || s.it[r + 1][c] == '^')) return false;
		if (s.door[r][c] >= 0 && (c + 1 >= s.C || (r + 1 < R && (s.fl[r + 1][c] == '.' || s.fl[r + 1][c + 1] == '.' || (s.fl[r + 1][c] != '#' && s.fl[r + 1][c + 1] != '#'))))) return false;
	}
	return s.it[0][0] == ' ' && s.it[0][1] != 'x' && s.door[0][0] < 0;
}
void print(const Street &s) {
	printf("grid %d %d\nmost", s.C, s.H);
	for (int h = 0; h < s.H; h++) printf(" %d", s.most[h]);
	printf("\n");
	for (int h = 0; h < s.H; h++) if (s.shout[h]) { printf("shout %d ", h); for (int k = 0; k < s.H; k++) if (s.shout[h] >> k & 1) printf("%d", k); printf("\n"); }
	for (int r = R - 1; r >= 0; r--) { printf("row "); for (int c = 0; c < s.C; c++) putchar(s.fl[r][c]); printf("\n"); }
	for (int r = 0; r < R; r++) for (int c = 0; c < s.C; c++) {
		if (s.door[r][c] >= 0) printf("door %d %d %d\n", r, c, s.door[r][c]);
		char i = s.it[r][c];
		if (i == ' ') continue;
		printf("%s %d %d ", i == '^' ? "step" : i == 'o' ? "bell" : i == 'h' ? "hush" : i == 'x' ? "creak" : "window", r, c);
		if (i == '^') printf("-"); else if (i == 'w') printf("%d", s.arg[r][c]); else for (int k = 0; k < s.H; k++) if (s.arg[r][c] >> k & 1) printf("%d", k);
		printf("\n");
	}
}
void report(const Street &s) {
	Play p(s); string way, w2; int a = p.best(false, &way), b = p.best(true, &w2);
	printf("# sure %d noises %d moves | wide %d noises %d moves | shut in %d\n# way %s\n", a / 200, a % 200, b / 200, b % 200, p.dead(), way.c_str());
}
int main(int n, char **v) {
	if (n > 1 && string(v[1]) == "check") {
		Street s; memset(s.door, -1, sizeof s.door); memset(s.it, ' ', sizeof s.it); memset(s.shout, 0, sizeof s.shout); memset(s.arg, 0, sizeof s.arg); memset(s.fl, '.', sizeof s.fl);
		string l, k; int row = R - 1;
		while (getline(cin, l)) {
			istringstream i(l); if (!(i >> k) || k[0] == '#') continue;
			auto bits = [](string x) { int b = 0; for (char c : x) if (isdigit(c)) b |= 1 << (c - '0'); return b; };
			if (k == "grid") i >> s.C >> s.H; else if (k == "most") for (int h = 0; h < s.H; h++) i >> s.most[h];
			else if (k == "row") { string x; i >> x; for (int c = 0; c < s.C; c++) s.fl[row][c] = x[c]; row--; }
			else if (k == "shout") { int h; string x; i >> h >> x; s.shout[h] = bits(x); }
			else { int r, c; string x; i >> r >> c >> x; if (k == "door") s.door[r][c] = stoi(x); else { s.it[r][c] = k == "step" ? '^' : k == "bell" ? 'o' : k == "hush" ? 'h' : k == "creak" ? 'x' : 'w'; s.arg[r][c] = k == "window" ? stoi(x) : bits(x); } }
		}
		if (!sound(s)) puts("# not sound");
		report(s); return 0;
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]);
	int C = atoi(v[3]), H = atoi(v[4]), nb = atoi(v[5]), nx = atoi(v[6]), nh = atoi(v[7]), ns = atoi(v[8]), nw = atoi(v[9]), nd = atoi(v[10]), cap = atoi(v[11]);
	auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	Street top; double tops = -1;
	auto place = [&](Street &s, char k) { for (int i = 0; i < 40; i++) { int r = rnd(R), c = 1 + rnd(C - 1); if (s.it[r][c] != ' ') continue; if (k == '^' && r == R - 1) continue; s.it[r][c] = k; s.fl[r][c] = '#'; if (k == '^') s.fl[r + 1][c] = '#'; s.arg[r][c] = k == 'w' ? rnd(H) : k == 'x' ? 1 << rnd(H) : k == '^' ? 0 : (1 + rnd((1 << H) - 1)) & (rnd(2) ? 31 : 1 + rnd((1 << H) - 1)); if (k != 'w' && k != '^' && !s.arg[r][c]) s.arg[r][c] = 1 << rnd(H); return; } };
	auto kinds = string(nb, 'o') + string(nx, 'x') + string(nh, 'h') + string(nw, 'w') + "^^^^";
	auto score = [&](const Street &s) -> double {
		if (!sound(s)) return -1;
		Play p(s); int a = p.best(true);
		if (a < 0) return -1;
		int noises = a / 200; if (noises == 0) return 0.1;
		double v = min(noises, cap) * 10 + min(a % 200, 60) * 0.1 - max(0, noises - cap) * 10;
		int b = p.best(false);
		if (b < 0) return v * 0.3;
		if (b / 200 != noises) return v * 0.5;
		v = max(1.0, v + worth(s)); return v > tops - 25 && p.dead() ? v * 0.7 : v;
	};
	while (gone() < secs) {
		Street s; s.C = C; s.H = H; memset(s.door, -1, sizeof s.door); memset(s.it, ' ', sizeof s.it); memset(s.arg, 0, sizeof s.arg); memset(s.shout, 0, sizeof s.shout); memset(s.fl, '.', sizeof s.fl);
		for (int h = 0; h < H; h++) s.most[h] = 1 + rnd(3);
		for (int i = 0; i < ns; i++) { int a = rnd(H), b = rnd(H); if (a != b) s.shout[a] |= 1 << b; }
		for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) { int q = rnd(10); s.fl[r][c] = r == 0 || q < 4 ? '#' : q < 6 ? '.' : 'a' + rnd(H); }
		for (char k : kinds) place(s, k);
		for (int i = 0; i < nd; i++) { int r = rnd(R), c = 1 + rnd(C - 2); s.door[r][c] = rnd(H); if (r + 1 < R) s.fl[r + 1][c] = s.fl[r + 1][c + 1] = '#'; }
		double now = score(s); int still = 0;
		while (still < 2500 && gone() < secs) {
			Street q = s;
			for (int m = 1 + rnd(3); m--;) {
				int r = rnd(R), c = rnd(C);
				switch (rnd(7)) {
				case 0: case 1: if (r) q.fl[r][c] = rnd(3) == 0 ? '.' : rnd(3) == 0 ? '#' : 'a' + rnd(H); break;
				case 2: { int a = -1, k = 0; for (int i = 0; i < R * MC; i++) if (i % MC < C && q.door[i / MC][i % MC] >= 0 && rnd(++k) == 0) a = i; if (a >= 0) q.door[a / MC][a % MC] = -1; int x = 1 + rnd(C - 2); q.door[r][x] = rnd(H); if (r + 1 < R) for (int e : {x, x + 1}) if (q.fl[r + 1][e] == '.') q.fl[r + 1][e] = '#'; break; }
				case 3: case 4: { int a = -1, k = 0; for (int i = 0; i < R * MC; i++) if (i % MC < C && q.it[i / MC][i % MC] != ' ' && rnd(++k) == 0) a = i; if (a >= 0) { char w = q.it[a / MC][a % MC]; q.it[a / MC][a % MC] = ' '; place(q, w); } break; }
				case 5: if (q.it[r][c] != ' ' && q.it[r][c] != '^') { if (q.it[r][c] == 'w') q.arg[r][c] = rnd(H); else if (q.it[r][c] == 'x') q.arg[r][c] = 1 << rnd(H); else { q.arg[r][c] ^= 1 << rnd(H); if (!q.arg[r][c]) q.arg[r][c] = 1 << rnd(H); } } break;
				case 6: if (rnd(2)) q.most[rnd(H)] = 1 + rnd(3); else if (ns) { int a = rnd(H), b = rnd(H); if (a != b) { memset(q.shout, 0, sizeof q.shout); for (int i = 0; i < ns; i++) { q.shout[a] |= 1 << b; a = rnd(H); b = rnd(H); if (a == b) break; } } } break;
				}
			}
			double e = score(q);
			if (e >= now || rnd(400) == 0) { if (e > now + 0.01) still = 0; s = q; now = e; } still++;
			if (now > tops) tops = now, top = s;
		}
	}
	// whatever can go without making it easier, goes
	int want = Play(top).best(true) / 200;
	double worthy = worth(top); auto fine = [&](const Street &q) { if (!sound(q)) return false; Play p(q); int a = p.best(true), b = p.best(false); return a >= 0 && b >= 0 && a / 200 == want && b / 200 == want && worth(q) >= worthy - 0.1 && p.dead() == 0; };
	if (fine(top)) for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) {
		Street q = top;
		if (q.door[r][c] >= 0) { q.door[r][c] = -1; if (fine(q)) top = q; q = top; }
		if (q.it[r][c] != ' ' && q.it[r][c] != 'w') { q.it[r][c] = ' '; if (fine(q)) top = q; q = top; }
		if (r && q.fl[r][c] != '.') { q.fl[r][c] = '.'; if (fine(q)) top = q; }
	}
	report(top); print(top);
}
