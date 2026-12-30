// Book 16: rooms whose laws are written in them. A law is "[thing] [not] [how]", its words stand in places on ledges, and
// he carries one word at a time (taking up, setting down, or changing the one he has for the one that stands there).
// The room is as its laws say at every moment, also while he carries a word. The door open, the room is done.
// Things are boards: W written, there; M turned about, left for right; U a storey higher; O open, gone. "not": W gone, the others
// plainly there. The door: open by O, or by "not W". The Wanderer (4): U, he leaps two storeys. A law short of its thing
// or its how says nothing. Of two laws on one thing the upper holds.
// Usage: find_laws SEED SECONDS THINGS WORDS NEGS SELF LOOSE MOST   |   find_laws check < room
#include <bits/stdc++.h>
using namespace std;
typedef unsigned long long U; const int R = 5, C = 12;
mt19937 rng; int rnd(int n) { return rng() % n; }
struct Law { int noun, r, c; bool loose, neg; int how, no; };          // how -1: no word there at first; no: "not" stands there
struct Room { int N; U thing[4]; vector<Law> laws; };                  // laws[0..] from the top of the page down
struct Slot { int law, kind, r, c, was; };                              // kind 0 thing, 1 not, 2 how
const char HOW[] = "WMUO";
int bit(int r, int c) { return r * C + c; }
U turned(U m) { U o = 0; for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) if (m >> bit(r, c) & 1) o |= 1ull << bit(r, C - 1 - c); return o; }
U raised(U m) { return (m << C) & ((1ull << (R * C)) - 1); }
vector<Slot> slots(const Room &g) { vector<Slot> s; for (int i = 0; i < (int)g.laws.size(); i++) { auto &l = g.laws[i]; int c = l.c; s.push_back({i, 2, l.r, c++, l.how}); if (l.neg) s.push_back({i, 1, l.r, c++, l.no ? 0 : -1}); if (l.loose) s.push_back({i, 0, l.r, c++, l.noun}); } return s; }
U ledges(const Room &g) { U m = (1ull << C) - 1; for (auto &s : slots(g)) m |= 1ull << bit(s.r, s.c); return m; }
struct Now { U on; bool open, high; };
Now holds(const Room &g, const vector<Slot> &s, U a, U ledge) {
	Now n{ledge, false, false}; int noun[8], how[8]; bool no[8] = {}; for (int i = 0; i < (int)g.laws.size(); i++) noun[i] = g.laws[i].loose ? -1 : g.laws[i].noun, how[i] = -1;
	for (int i = 0; i < (int)s.size(); i++) { int w = int(a >> (4 * i) & 15) - 1; if (s[i].kind == 0) noun[s[i].law] = w; else if (s[i].kind == 1) no[s[i].law] = w >= 0; else how[s[i].law] = w; }
	bool said[6] = {}; for (int i = 0; i < (int)g.laws.size(); i++) { int t = noun[i], h = how[i]; if (t < 0 || h < 0 || said[t]) continue; said[t] = true;
		if (t == 0) n.open = no[i] ? h == 0 : h == 3; else if (t == 4) n.high = h == 2 && !no[i];
		else { U m = g.thing[t]; n.on |= no[i] ? (h == 0 ? 0 : m) : h == 0 ? m : h == 1 ? turned(m) : h == 2 ? raised(m) : 0; } }
	return n;
}
void go(const Now &n, int p, bool wide, vector<pair<int, char>> &out) {
	out.clear(); int r = p / C, c = p % C; auto on = [&](int r, int c) { return r >= 0 && r < R && c >= 0 && c < C && (n.on >> bit(r, c) & 1); }; auto fall = [&](int r, int c) { while (!on(r, c)) r--; return bit(r, c); };
	for (int d = -1; d < 2; d += 2) if (c + d >= 0 && c + d < C) { out.push_back({fall(r, c + d), d > 0 ? 'r' : 'l'}); if (!n.high && on(r + 1, c + d)) out.push_back({bit(r + 1, c + d), d > 0 ? 'R' : 'L'}); }
	if (n.high && on(r + 2, c)) out.push_back({bit(r + 2, c), 'u'}); else if (on(r + 1, c)) out.push_back({bit(r + 1, c), 'u'});
	if (r > 0) out.push_back({fall(r - 1, c), 'd'});
	if (!wide) return;
	int B = n.high ? 7 : 5; bool seen[R + 2][C][8] = {}; vector<array<int, 3>> q; auto add = [&](int r, int c, int b) { b = min(b, B); if (r < 0 || r > R || c < 0 || c >= C || seen[r][c][b]) return; seen[r][c][b] = true; q.push_back({r, c, b}); };
	for (int k = 0; k <= (n.high ? 2 : 1); k++) add(r + k, c, B - 1);
	for (size_t i = 0; i < q.size(); i++) { auto [r, c, b] = q[i]; if (on(r, c)) out.push_back({bit(r, c), 'x'}); if (b > 0) add(r, c - 1, b - 1), add(r, c + 1, b - 1); add(r - 1, c, b + 1); }
}
// fewest words taken up, set down or changed till the door is open; -1 if it cannot be, -2 if there is too much to look at
int solve(const Room &g, bool wide, string *way = nullptr, size_t cap = 60000) {
	auto s = slots(g); U ledge = ledges(g), a0 = 0; for (int i = 0; i < (int)s.size(); i++) a0 |= U(s[i].was + 1) << (4 * i);
	struct Node { U a; int hand, kind, at, from; string by; }; vector<Node> q; unordered_map<U, U> seen; vector<int> depth;
	auto key = [&](U a, int h, int k) { return a | U(h + 1) << 48 | U(k) << 52; }; q.push_back({a0, -1, 0, 0, -1, ""}); depth.push_back(0); vector<pair<int, char>> to;
	for (size_t i = 0; i < q.size(); i++) {
		if (q.size() > cap) return -2; Node x = q[i]; Now n = holds(g, s, x.a, ledge);
		if (n.open) { if (way) { string w = x.by; for (int k = x.from; k >= 0; k = q[k].from) w = q[k].by + w; *way = w; } return depth[i]; }
		U &was = seen[key(x.a, x.hand, x.kind)]; vector<int> p{x.at}, back(R * C, -2); string by(R * C, ' '); back[x.at] = -1; if (was >> x.at & 1) continue; U fresh = 1ull << x.at;
		for (size_t j = 0; j < p.size(); j++) { go(n, p[j], wide, to); for (auto &o : to) if (back[o.first] == -2 && !(was >> o.first & 1)) back[o.first] = p[j], by[o.first] = o.second, fresh |= 1ull << o.first, p.push_back(o.first); }
		was |= fresh;
		for (int k = 0; k < (int)s.size(); k++) { int at = bit(s[k].r, s[k].c); if (!(fresh >> at & 1)) continue; int w = int(x.a >> (4 * k) & 15) - 1; if (x.hand < 0 && w < 0) continue; if (x.hand >= 0 && x.kind != s[k].kind) continue;
			if (x.hand >= 0 && w == x.hand) continue; Node y{(x.a & ~(15ull << (4 * k))) | U(x.hand + 1) << (4 * k), w, w < 0 ? 0 : s[k].kind, at, (int)i, ""}; Now m = holds(g, s, y.a, ledge); int r = s[k].r; while (!(m.on >> bit(r, s[k].c) & 1)) r--; y.at = bit(r, s[k].c);
			if (seen.count(key(y.a, y.hand, y.kind)) && (seen[key(y.a, y.hand, y.kind)] >> y.at & 1)) continue;
			if (way) { for (int z = at; back[z] >= 0; z = back[z]) y.by += by[z]; reverse(y.by.begin(), y.by.end()); y.by += 'e'; } q.push_back(y); depth.push_back(depth[i] + 1); }
	}
	return -1;
}
bool sound(const Room &g) {
	bool used[R][C] = {}; for (auto &l : g.laws) { int w = 1 + l.neg + l.loose; if (l.r < 0 || l.r > 3 || l.c < 0 || l.c + w > C) return false; for (int k = 0; k < w; k++) { if (used[l.r][l.c + k]) return false; used[l.r][l.c + k] = true; } }
	for (auto &l : g.laws) if (l.r + 1 < R) for (int k = 0; k < 1 + l.neg + l.loose; k++) if (l.r + 1 < 4 && used[l.r + 1][l.c + k]) return false;     // a law right over another would be read as one
	for (int t = 1; t <= g.N; t++) { int n = __builtin_popcountll(g.thing[t]); if (n < 2 || n > 7) return false; } return true;
}
double worth(const Room &g, int most) {
	if (!sound(g)) return -1; int a = solve(g, false); if (a == 0) return -1; if (a < 0) return a == -2 ? 1 : 0; int b = solve(g, true); if (b < 0) return 1; int n = 0; for (int t = 1; t <= g.N; t++) n += __builtin_popcountll(g.thing[t]);
	return 100 + 10.0 * min(b, most) - 14.0 * (a - b) - 6.0 * max(0, a - most) - 0.2 * n;
}
void print(const Room &g) {
	string w; int a = solve(g, false, &w, 4000000), b = solve(g, true, nullptr, 4000000); printf("# sure %d words | wide %d | %d moves\n# way %s\n", a, b, (int)w.size(), w.c_str());
	for (auto &l : g.laws) printf("law %d %d %d %c %c %c\n", l.noun, l.r, l.c, l.loose ? 'l' : '-', l.neg ? (l.no ? 'n' : '_') : '-', l.how < 0 ? '_' : HOW[l.how]);
	for (int t = 1; t <= g.N; t++) { printf("thing %d", t); for (int r = 1; r < R; r++) for (int c = 0; c < C; c++) if (g.thing[t] >> bit(r, c) & 1) printf(" %d,%d", r, c); puts(""); }
}
int main(int n, char **v) {
	Room g; g.N = 0; memset(g.thing, 0, sizeof g.thing);
	if (string(v[1]) == "check") { string l; while (getline(cin, l)) { stringstream s(l); string k; s >> k; if (k == "law") { Law w; char a, b, c; s >> w.noun >> w.r >> w.c >> a >> b >> c; w.loose = a == 'l'; w.neg = b != '-'; w.no = b == 'n'; w.how = c == '_' ? -1 : int(strchr(HOW, c) - HOW); g.laws.push_back(w); } else if (k == "thing") { int t; s >> t; g.N = max(g.N, t); string p; while (s >> p) { int r, c; sscanf(p.c_str(), "%d,%d", &r, &c); g.thing[t] |= 1ull << bit(r, c); } } } if (!sound(g)) puts("# not sound"); print(g); return 0; }
	rng.seed(atoi(v[1])); double secs = atof(v[2]); int N = atoi(v[3]); string words = v[4]; int negs = atoi(v[5]), self = atoi(v[6]), loose = atoi(v[7]), most = atoi(v[8]); auto t0 = chrono::steady_clock::now(); auto gone = [&] { return chrono::duration<double>(chrono::steady_clock::now() - t0).count(); };
	auto strip = [&] { U m = 0; for (int k = 1 + rnd(2); k--;) { int r = 1 + rnd(R - 1), c = rnd(C), w = 1 + rnd(3); for (int x = c; x < min(C, c + w); x++) m |= 1ull << bit(r, x); } return m; };
	auto fresh = [&] { Room g; g.N = N; memset(g.thing, 0, sizeof g.thing); for (int t = 1; t <= N; t++) g.thing[t] = strip();
		vector<int> ns{0}; for (int t = 1; t <= N; t++) ns.push_back(t); if (self) ns.push_back(4); shuffle(ns.begin(), ns.end(), rng); string h = words; h.resize(ns.size(), '_'); shuffle(h.begin(), h.end(), rng);
		for (int i = 0; i < (int)ns.size(); i++) g.laws.push_back({ns[i], rnd(4), rnd(C - 2), i < loose, false, h[i] == '_' ? -1 : int(strchr(HOW, h[i]) - HOW), 0}); shuffle(g.laws.begin(), g.laws.end(), rng);
		for (int k = 0; k < min<int>(negs + (negs > 0), g.laws.size()); k++) { g.laws[k].neg = true; g.laws[k].no = k < negs; } shuffle(g.laws.begin(), g.laws.end(), rng); return g; };
	Room best = fresh(); double top = -9;
	while (gone() < secs) {
		Room a = fresh(); double s = worth(a, most), t1 = gone(), len = secs / 5;
		while (gone() < min(secs, t1 + len)) {
			Room b = a; for (int k = 1 + rnd(2); k--;) { int i = rnd(b.laws.size()), j = rnd(b.laws.size()); switch (rnd(8)) {
				case 0: b.laws[i].r = rnd(4); b.laws[i].c = rnd(C); break; case 1: b.laws[i].c += rnd(2) * 2 - 1; break; case 2: swap(b.laws[i].how, b.laws[j].how); break;
				case 3: swap(b.laws[i], b.laws[j]); break; case 4: b.thing[1 + rnd(N)] = strip(); break; case 5: if (b.laws[i].neg && b.laws[j].neg) swap(b.laws[i].no, b.laws[j].no); else swap(b.laws[i].neg, b.laws[j].neg), swap(b.laws[i].no, b.laws[j].no); break;
				default: b.thing[1 + rnd(N)] ^= 1ull << bit(1 + rnd(R - 1), rnd(C)); } }
			double w = worth(b, most), T = 8.0 * (1 - (gone() - t1) / len) + 0.05; if (w >= s || exp((w - s) / T) * 1000 > rnd(1000)) a = b, s = w; if (s > top) top = s, best = a;
		}
	}
	print(best);
}
