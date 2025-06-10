extension Compare on bool {
  int compareTo(bool f) => (this ? 1 : 0).compareTo(f ? 1 : 0);
}
