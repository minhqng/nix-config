_:

# Goodix 27c6:639c match-on-chip sensor, driven by libfprint's goodixmoc driver
# (verified to open and enumerate on this machine; prints are stored on the sensor).
{
  services.fprintd = {
    enable = true;
    # Opt-in per PAM service instead of nixpkgs' default of "every service".
    enablePam = false;
  };

  security.pam.services = {
    # Interactive elevation: finger or password.
    sudo.fprintAuth = true;
    # Dux Shell's polkit agent detects pam_fprintd in this stack and shows a fingerprint flow.
    polkit-1.fprintAuth = true;

    # Deliberately password-only (the default with enablePam = false):
    # - greetd: the login password is what unlocks the GNOME Keyring for the session.
    # - login:  TTY logins, and the password path of the Dux lock screen. Dux runs its
    #           own fingerprint PAM stack in parallel on the lock screen ("enableFprint").
  };
}
