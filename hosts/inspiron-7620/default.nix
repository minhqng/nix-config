_:

{
  imports = [
    ./common.nix
    ../../profiles/desktop-nun.nix
  ];

  # Keep GNOME isolated via non-inherited specialisation so GDM/GNOME and greetd/Umbriel/Noctalia never cross-contaminate.
  specialisation.gnome = {
    inheritParentConfig = false;

    configuration = {
      imports = [
        ./common.nix
        ../../profiles/desktop-gnome.nix
      ];
    };
  };
}
