import 'dart:io';

import 'package:flutter_rust_bridge_hooks/flutter_rust_bridge_hooks.dart';

import 'linkedit_align.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    await const FlutterRustBridgeNativeAssetsBuilder(cratePath: 'rust')
        .run(input: input, output: output);
    final cargoTarget = Platform.environment['CARGO_TARGET_DIR'];
    await alignRustLibraries([
      Directory.fromUri(input.outputDirectory),
      if (cargoTarget != null && cargoTarget.isNotEmpty) Directory(cargoTarget),
    ]);
  });
}
