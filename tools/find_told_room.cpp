// Finds the rooms of book 14 (docs/BOOK14_SLEEPLESS_CHILD.md). A room is a tale told in pictures. A picture covers a part
// of it, and there only its own boards are, and its own gaps: of two that overlap, the one told later is the one that is.
// At a picture's toy it is told again, so it comes last. The child is met in several places, one after another, and each
// meeting but the last adds a picture to the tale's end.
// g++ -O2 -std=c++17 -o find tools/find_told_room.cpp
// find SEED SECONDS FIRST MEETINGS MOST_TELLINGS      FIRST pictures to begin with; prints the best room found
// find check < room
// "Sure" moves are those anyone can make; "wide" ones all that a skilled player might, steering and dashing in the air.
// A room is good when both need as many tellings at the least, and no state the wide ones reach is shut in.
#include <bits/stdc++.h>
using namespace std;
const int R = 6, C = 12;                                // rows one can stand on, 0 the ground
mt19937 rng;
int rnd(int n) { return rng() % n; }
struct Pic { int c, r, w, h, tr, tc; char b[R][C]; };   // left column, lowest row, size, its toy's cell, its boards by cell of the room
struct Room { int first = 1; char bo[R][C]; vector<Pic> p; vector<array<int, 2>> kid; };
struct Play {
	const Room &g; int K, N; vector<vector<int>> tale; vector<int> met; map<pair<int, vector<int>>, int> no;
	vector<array<unsigned short, R>> top; vector<vector<int>> told; vector<int> next;
	int add(int k, const vector<int> &o) {
		auto it = no.find({k, o}); if (it != no.end()) return it->second;
		int i = tale.size(); no[{k, o}] = i; tale.push_back(o); met.push_back(k); return i;
	}
	Play(const Room &q) : g(q), K(q.kid.size()), N(q.p.size()) {
		vector<int> o; for (int i = 0; i < g.first; i++) o.push_back(i); add(0, o);
		for (size_t i = 0; i < tale.size(); i++) {
			int k = met[i]; vector<int> t = tale[i]; array<unsigned short, R> m;
			for (int r = 0; r < R; r++) { m[r] = 0; for (int c = 0; c < C; c++) {
				bool on = r == 0 || g.bo[r][c] == '#';
				if (r) for (int j = t.size(); j--;) { auto &p = g.p[t[j]]; if (c >= p.c && c < p.c + p.w && r >= p.r && r < p.r + p.h) { on = p.b[r][c] == '#'; break; } }
				if (on) m[r] |= 1 << c;
			} }
			top.push_back(m); told.push_back(vector<int>(N, -1)); next.push_back(-1);
			if (k == K) continue;
			for (int j : t) if (j != t.back()) { vector<int> u; for (int x : t) if (x != j) u.push_back(x); u.push_back(j); int a = add(k, u); told[i][j] = a; }
			vector<int> u = t; if ((int)u.size() < N) u.push_back(u.size()); int a = add(k + 1, u); next[i] = a;
		}
	}
	bool on(int r, int c, int o) const { return top[o][r] >> c & 1; }
	int size() const { return tale.size() * R * C; }
	int id(int r, int c, int o) const { return (o * R + r) * C + c; }
	int fall(int r, int c, int o) const { while (!on(r, c, o)) r--; return r; }
	struct To { int s; char m; int cost; };
	void go(int st, bool wide, vector<To> &out) const {
		out.clear(); int c = st % C, r = st / C % R, o = st / C / R;
		for (int d = -1; d < 2; d += 2) {
			int n = c + d; if (n < 0 || n >= C) continue;
			out.push_back({id(fall(r, n, o), n, o), d > 0 ? 'r' : 'l', 0});
			if (r + 1 < R && on(r + 1, n, o)) out.push_back({id(r + 1, n, o), d > 0 ? 'R' : 'L', 0});
		}
		if (r + 1 < R && on(r + 1, c, o)) out.push_back({id(r + 1, c, o), 'u', 0});
		if (r > 0) out.push_back({id(fall(r - 1, c, o), c, o), 'd', 0});
		for (int j = 0; j < N; j++) if (told[o][j] >= 0 && g.p[j].tr == r && g.p[j].tc == c) out.push_back({id(fall(r, c, told[o][j]), c, told[o][j]), 't', 1});
		if (met[o] < K && g.kid[met[o]][0] == r && g.kid[met[o]][1] == c) out.push_back({id(fall(r, c, next[o]), c, next[o]), 'w', 0});
		if (!wide) return;
		static vector<array<int, 3>> q; static int seen[R][C][6], now = 0; q.clear(); now++;
		auto add = [&](int r, int c, int b) { b = min(b, 5); if (r < 0 || r >= R || c < 0 || c >= C || seen[r][c][b] == now) return; seen[r][c][b] = now; q.push_back({r, c, b}); };
		add(r, c, 4); add(r + 1, c, 4);                   // two cells of a jump and two of a dash
		for (size_t i = 0; i < q.size(); i++) {
			auto [r, c, b] = q[i]; if (on(r, c, o)) out.push_back({id(r, c, o), 'x', 0});
			if (b > 0) add(r, c - 1, b - 1), add(r, c + 1, b - 1);
			add(r - 1, c, b + 1);
		}
	}
	// one cheapest way, a telling costing 200 moves. Gives the tellings * 200 + the moves
	int best(bool wide, string *way = nullptr, vector<int> *seen = nullptr, vector<int> *through = nullptr) const {
		vector<int> cost(size(), INT_MAX), from; string by; if (way) from.assign(size(), -1), by.assign(size(), ' ');
		int got = -1; vector<vector<int>> q(1); vector<To> out; cost[0] = 0; q[0].push_back(0);
		for (size_t k = 0; k < q.size(); k++) for (size_t i = 0; i < q[k].size(); i++) {
			int a = q[k][i]; if (cost[a] != (int)k) continue;
			if (seen) seen->push_back(a);
			if (met[a / C / R] == K) { if (got < 0) { got = a; if (!seen) goto done; } continue; }
			go(a, wide, out);
			for (auto &o : out) { size_t n = k + 1 + o.cost * 200; if ((int)n < cost[o.s]) { cost[o.s] = n; if (way) from[o.s] = a, by[o.s] = o.m; if (q.size() <= n) q.resize(n + 1); q[n].push_back(o.s); } }
		}
	done:
		if (got < 0) return -1;
		if (way) { for (int a = got; from[a] >= 0; a = from[a]) { *way += by[a]; if (through) through->push_back(from[a]); } reverse(way->begin(), way->end()); if (through) reverse(through->begin(), through->end()); }
		return cost[got];
	}
	int dead() const {
		vector<int> all, q; best(true, nullptr, &all); int left = 0; vector<char> ok(size(), 0); vector<vector<int>> back(size()); vector<To> out;
		for (int a : all) { if (met[a / C / R] == K) { ok[a] = 1; q.push_back(a); continue; } go(a, false, out); for (auto &o : out) back[o.s].push_back(a); }
		for (size_t i = 0; i < q.size(); i++) for (int b : back[q[i]]) if (!ok[b]) ok[b] = 1, q.push_back(b);
		for (int a : all) left += !ok[a];
		return left;
	}
};
bool sound(const Room &g) {
	set<pair<int, int>> at; for (auto &p : g.p) if (p.tc < 1 || !at.insert({p.tr, p.tc}).second) return false;
	for (auto &k : g.kid) if (k[0] < 1 || k[1] < 1 || !at.insert({k[0], k[1]}).second) return false;
	for (size_t i = 1; i < g.kid.size(); i++) if (abs(g.kid[i][0] - g.kid[i - 1][0]) + abs(g.kid[i][1] - g.kid[i - 1][1]) < 3) return false;
	return true;
}
double worth(const Room &g, int cap) {
	Play p(g); string way; vector<int> st; if (p.best(false, &way, nullptr, &st) < 0) return 0;
	int t = 0, high = 0; set<int> who, when;
	for (size_t i = 0; i < way.size(); i++) if (way[i] == 't') { t++; high += st[i] / C % R > 0; who.insert(st[i] / C % R * C + st[i] % C); when.insert(p.met[st[i] / C / R]); }
	return 10.0 * min(t, cap) - 12.0 * max(0, t - cap) + 3.0 * who.size() + 5.0 * when.size() + 1.0 * high + 0.2 * min<int>(way.size(), 90);
}
void report(const Room &g) {
	Play p(g); string way; int a = p.best(false, &way), b = p.best(true);
	printf("# sure %d tellings %d moves | wide %d | shut in %d | states %d\n# way %s\n", (int)count(way.begin(), way.end(), 't'), (int)way.size(), b / 200, a < 0 ? -1 : p.dead(), p.size(), way.c_str());
}
void print(const Room &g) {
	for (int r = R - 1; r > 0; r--) { printf("row "); for (int c = 0; c < C; c++) putchar(g.bo[r][c]); printf("\n"); }
	printf("first %d\n", g.first);
	for (auto &p : g.p) { printf("pic %d %d %d %d %d %d ", p.c, p.r, p.w, p.h, p.tr, p.tc); for (int r = p.r + p.h - 1; r >= p.r; r--) { for (int c = p.c; c < p.c + p.w; c++) putchar(p.b[r][c]); if (r > p.r) putchar('/'); } printf("\n"); }
	for (auto &k : g.kid) printf("child %d %d\n", k[0], k[1]);
}
int main(int n, char **v) {
	Room g; memset(g.bo, '.', sizeof g.bo);
	if (n > 1 && string(v[1]) == "check") {
		string l, k; int row = R - 1;
		while (getline(cin, l)) {
			istringstream i(l); if (!(i >> k) || k[0] == '#') continue;
			if (k == "row") { string x; i >> x; for (int c = 0; c < C; c++) g.bo[row][c] = x[c]; row--; }
			if (k == "first") i >> g.first;
			if (k == "pic") { Pic p; string x; memset(p.b, '.', sizeof p.b); i >> p.c >> p.r >> p.w >> p.h >> p.tr >> p.tc >> x; for (int r = 0; r < p.h; r++) for (int c = 0; c < p.w; c++) p.b[p.r + p.h - 1 - r][p.c + c] = x[r * (p.w + 1) + c]; g.p.push_back(p); }
			if (k == "child") { int r, c; i >> r >> c; g.kid.push_back({r, c}); }
		}
		if (!sound(g)) puts("# not sound");
		report(g); return 0;
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]); int first = atoi(v[3]), K = atoi(v[4]), cap = atoi(v[5]), N = first + K - 1;
	auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	auto frame = [&](Pic &p) { p.w = 3 + rnd(4); p.h = 2 + rnd(3); p.c = rnd(C - p.w + 1); p.r = 1 + rnd(R - p.h); };
	auto seat = [&](Pic &p) { p.tr = rnd(3) ? rnd(R - 1) : 0; p.tc = 1 + rnd(C - 1); };
	auto fresh = [&] { Pic p; frame(p); seat(p); for (auto &l : p.b) for (char &x : l) x = rnd(10) < 3 ? '#' : '.'; return p; };
	auto trim = [&](Room &g) { for (auto &p : g.p) for (int r = 0; r < R; r++) for (int c = 0; c < C; c++) if (r < p.r || r >= p.r + p.h || c < p.c || c >= p.c + p.w) p.b[r][c] = '.'; };
	double tops = -1; Room top = g;
	auto score = [&](const Room &g, double now) -> double {
		if (!sound(g)) return -1;
		Play p(g); int a = p.best(false);
		if (a < 0) { vector<int> all; p.best(false, nullptr, &all); int most = 0; for (int x : all) most = max(most, p.met[x / C / R]); return 0.1 + most; }
		int t = a / 200; if (t == 0) return 4;
		double x = 5 + worth(g, cap); if (x < now) return x * 0.5;
		if (p.best(true) / 200 != t) return x * 0.5;
		return p.dead() ? x * 0.7 : x;
	};
	while (gone() < secs) {
		Room s = g; s.first = first; for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) s.bo[r][c] = rnd(10) < 2 ? '#' : '.';
		for (int i = 0; i < N; i++) s.p.push_back(fresh());
		for (int i = 0; i < K; i++) s.kid.push_back({2 + rnd(R - 2), 1 + rnd(C - 1)});
		double now = score(s, 0); int still = 0;
		while (still < 4000 && gone() < secs) {
			Room q = s;
			for (int m = 1 + rnd(3); m--;) {
				int i = rnd(N), r = 1 + rnd(R - 1), c = rnd(C); Pic &p = q.p[i];
				switch (rnd(9)) {
				case 0: q.bo[r][c] = q.bo[r][c] == '#' ? '.' : '#'; break;
				case 1: case 2: case 3: { int y = p.r + rnd(p.h), x = p.c + rnd(p.w); p.b[y][x] = p.b[y][x] == '#' ? '.' : '#'; break; }
				case 4: frame(p); break;
				case 5: seat(p); break;
				case 6: q.kid[rnd(K)] = {2 + rnd(R - 2), 1 + rnd(C - 1)}; break;
				case 7: p = fresh(); break;
				case 8: { int d = rnd(4); if (d == 0 && p.c + p.w < C && p.w < 7) p.w++; if (d == 1 && p.w > 3) p.w--; if (d == 2 && p.r + p.h < R && p.h < 4) p.h++; if (d == 3 && p.h > 2) p.h--; break; }
				}
			}
			double e = score(q, now);
			if (e >= now || rnd(500) == 0) { if (e > now + 0.01) still = 0; s = q; now = e; } still++;
			if (now > tops) tops = now, top = s;
		}
	}
	trim(top); int want = Play(top).best(true) / 200; double worthy = worth(top, cap);
	auto fine = [&](const Room &q) { Play p(q); int a = p.best(true), b = p.best(false); return a >= 0 && b >= 0 && a / 200 == want && b / 200 == want && worth(q, cap) >= worthy - 0.3 && p.dead() == 0; };
	if (fine(top)) {                                       // boards that serve nothing go
		for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) if (top.bo[r][c] == '#') { Room q = top; q.bo[r][c] = '.'; if (fine(q)) top = q; }
		for (size_t i = 0; i < top.p.size(); i++) for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) if (top.p[i].b[r][c] == '#') { Room q = top; q.p[i].b[r][c] = '.'; if (fine(q)) top = q; }
	}
	report(top); print(top);
}
