// Book 15: what seven doors tell of one room. The room is a row of things, each a shape and a colour: 0 and 1 are tall, 2 and
// 3 are short; a is red, b blue, c green. A door shows it in its own way, always the same way:
//   0 said       one thing only is right, the others are wholly wrong, shape and colour
//   1 hidden     where every thing of one shape stands, covered, and not which shape
//   2 witness    tall and short in their order, but beginning at another place
//   3 stranger   from the other side, so mirrored: which things are red, and which are not
//   4 written    a thread between neighbours of one colour, and between no others
//   5 erased     in each place something that was not there: neither its shape nor its colour
//   6 forgotten  every kind of thing there was, and neither where nor how many
// A room is kept if exactly one row of things fits all its doors, and no few of them would do.
// Usage: find_accounts SEED SECONDS PLACES DOORS(e.g. 0235)   |   find_accounts check < room
#include <bits/stdc++.h>
using namespace std;
mt19937 rng; int rnd(int n) { return rng() % n; }
int P; string D;
typedef array<int, 6> Row;                             // each shape * 3 + colour
struct Told { Row said{}, erased{}; int kinds = 0, hidden = 0, seen = 0, far = 0, thread = 0; };
struct Seen { unsigned short kinds; unsigned char shape[4], high, red, thread; Row t; };      // what the doors ask of a row
Seen look(const Row &t) {
	Seen s{}; s.t = t; for (int i = 0; i < P; i++) { s.kinds |= 1 << t[i]; s.shape[t[i] / 3] |= 1 << i; s.high |= (t[i] / 3 < 2) << i; s.red |= (t[i] % 3 == 0) << (P - 1 - i); if (i + 1 < P) s.thread |= (t[i] % 3 == t[i + 1] % 3) << i; } return s;
}
int turned(int m, int k) { return (m >> k | m << (P - k)) & ((1 << P) - 1); }
bool apart(int a, int b) { return a / 3 != b / 3 && a % 3 != b % 3; }
bool fits(char d, const Seen &s, const Told &w) {
	switch (d) {
	case '0': { int ok = 0; for (int i = 0; i < P; i++) if (s.t[i] == w.said[i]) ok++; else if (!apart(s.t[i], w.said[i])) return false; return ok == 1; }
	case '1': return w.hidden == s.shape[0] || w.hidden == s.shape[1] || w.hidden == s.shape[2] || w.hidden == s.shape[3];
	case '2': for (int k = 1; k < P; k++) if (turned(s.high, k) == w.seen) return true; return false;
	case '3': return s.red == w.far;
	case '4': return s.thread == w.thread;
	case '5': for (int i = 0; i < P; i++) if (!apart(s.t[i], w.erased[i])) return false; return true;
	}
	return s.kinds == w.kinds;
}
int other(int t) { return (t / 3 + 1 + rnd(3)) % 4 * 3 + (t % 3 + 1 + rnd(2)) % 3; }
Told tell(const Row &t) {
	Told w; Seen s = look(t); int k = rnd(P); for (int i = 0; i < P; i++) w.said[i] = i == k ? t[i] : other(t[i]), w.erased[i] = other(t[i]);
	w.hidden = s.shape[t[rnd(P)] / 3]; w.seen = turned(s.high, 1 + rnd(P - 1)); w.far = s.red; w.thread = s.thread; w.kinds = s.kinds; return w;
}
vector<Seen> every;
void all() { long n = 1; for (int i = 0; i < P; i++) n *= 12; every.clear(); for (long a = 0; a < n; a++) { Row t{}; long b = a; for (int i = 0; i < P; i++) t[i] = b % 12, b /= 12; every.push_back(look(t)); } }
// {rows that fit all, doors that could be left out, the fewest doors that would do, rows the best two leave}
array<long, 4> weigh(const Told &w) {
	int n = D.size(), f = (1 << n) - 1, spare = 0, few = n; vector<long> by(1 << n, 0);
	for (auto &s : every) { int m = 0; for (int d = 0; d < n; d++) m |= fits(D[d], s, w) << d; by[m]++; }
	for (int d = 0; d < n; d++) for (int m = 0; m <= f; m++) if (!(m >> d & 1)) by[m] += by[m | 1 << d];      // now: rows that fit at least these
	long two = LONG_MAX; for (int m = 0; m <= f; m++) { int k = __builtin_popcount(m); if (by[m] == 1) few = min(few, k); if (k == 2) two = min(two, by[m]); if (k == n - 1) spare += by[m] == 1; }
	return {by[f], spare, few, two};
}
string th(int t) { return string(1, '0' + t / 3) + char('a' + t % 3); }
void print(const Row &t, const Told &w) {
	auto row = [&](const char *n, auto f) { printf("%s", n); for (int i = 0; i < P; i++) printf(" %s", f(i).c_str()); puts(""); };
	vector<int> kinds; for (int k = 0; k < 12; k++) if (w.kinds >> k & 1) kinds.push_back(k);
	row("is", [&](int i) { return th(t[i]); });
	for (char d : D) { string n = string("tell ") + d; row(n.c_str(), [&](int i) -> string {
		switch (d) { case '0': return th(w.said[i]); case '1': return w.hidden >> i & 1 ? "?-" : "--"; case '2': return w.seen >> i & 1 ? "T-" : "S-"; case '3': return w.far >> i & 1 ? "-a" : "-?"; case '4': return w.thread >> i & 1 ? "=-" : "--"; case '5': return th(w.erased[i]); } return i < (int)kinds.size() ? th(kinds[i]) : "--"; }); }
}
int main(int n, char **v) {
	Row t{}; Told w;
	if (n > 1 && string(v[1]) == "check") {
		string l, k, x; while (getline(cin, l)) { istringstream i(l); k = ""; i >> k; auto un = [](string s) { return (s[0] - '0') * 3 + s[1] - 'a'; };
			if (k == "is") { P = 0; while (i >> x) t[P++] = un(x); }
			if (k == "tell") { char d; i >> d; D += d; for (int j = 0; i >> x; j++) { if (d == '0') w.said[j] = un(x); if (d == '1') w.hidden |= (x[0] == '?') << j; if (d == '2') w.seen |= (x[0] == 'T') << j; if (d == '3') w.far |= (x[1] == 'a') << j; if (d == '4') w.thread |= (x[0] == '=') << j; if (d == '5') w.erased[j] = un(x); if (d == '6' && x != "--") w.kinds |= 1 << un(x); } } }
		all(); bool ok = true; for (char d : D) ok &= fits(d, look(t), w); auto g = weigh(w); printf("# fits %d | rows %ld | doors to spare %ld | fewest that would do %ld | two leave %ld\n", ok, g[0], g[1], g[2], g[3]); return 0;
	}
	rng.seed(atoi(v[1])); double secs = atof(v[2]); P = atoi(v[3]); D = v[4]; all(); auto t0 = chrono::steady_clock::now(); array<long, 4> best{0, 9, 0, 0}; long tries = 0; Row bt{}; Told bw;
	while (chrono::duration<double>(chrono::steady_clock::now() - t0).count() < secs) {
		for (int i = 0; i < P; i++) t[i] = rnd(12); set<int> sh, co; for (int i = 0; i < P; i++) sh.insert(t[i] / 3), co.insert(t[i] % 3); if ((int)sh.size() < min(P - 1, 3) || co.size() < 2) continue;
		w = tell(t); bool ok = true; for (char d : D) ok &= fits(d, look(t), w); if (!ok) continue;                       // a turned row may look the same as the unturned
		tries++; auto g = weigh(w); if (g[0] == 1 && make_tuple(-g[1], g[2], g[3]) > make_tuple(-best[1], best[2], best[3])) best = g, bt = t, bw = w;
	}
	printf("# %ld tries | doors to spare %ld | fewest that would do %ld | two leave %ld\n", tries, best[1], best[2], best[3]); if (best[2]) print(bt, bw);
}
