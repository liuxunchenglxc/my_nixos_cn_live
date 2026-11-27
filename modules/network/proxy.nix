{
  # The client is present in the ISO, but deliberately does not auto-start and
  # does not enable TUN mode. The user imports their own subscription/profile
  # after boot; no private URL, token or account data belongs in this repo.
  programs.clash-verge = {
    enable = true;
    autoStart = false;
    tunMode = false;
  };
}
