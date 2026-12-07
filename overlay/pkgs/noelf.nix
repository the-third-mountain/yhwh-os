{ lib, stdenv, src, nasm, bash }:

stdenv.mkDerivation {
  pname = "noelf";
  version = "unstable";
  inherit src;

  nativeBuildInputs = [ nasm ];
  buildInputs = [ bash ];

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/LD "$out/bin/ld.bin"
    for command in mkdir rmdir; do
      install -Dm644 "bin/$command.bin" "$out/lib/noelf/$command.bin"
      cat > "$out/bin/LD-$command" <<EOF
    #!${bash}/bin/bash
    exec "$out/bin/ld.bin" "$out/lib/noelf/$command.bin" "\$@"
    EOF
      chmod +x "$out/bin/LD-$command"
    done

    runHook postInstall
  '';

  meta = {
    description = "A loader for raw x86 machine code";
    mainProgram = "ld.bin";
    platforms = [ "x86_64-linux" ];
  };
}
