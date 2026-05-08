enum AppRole {
  customer,
  owner;

  static AppRole? tryParse(String? raw) {
    if (raw == null) return null;
    for (final r in AppRole.values) {
      if (r.name == raw) return r;
    }
    return null;
  }
}

