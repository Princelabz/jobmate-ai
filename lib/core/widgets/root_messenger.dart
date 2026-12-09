import 'package:material_ui/material_ui.dart';

/// Root scaffold messenger key, attached to [MaterialApp.router] in
/// app.dart so snackbars can be shown from anywhere — including after a
/// navigation replaces the context that triggered them.
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
