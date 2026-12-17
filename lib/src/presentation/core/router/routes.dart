/// The app's named routes. [path] is the URL segment handed to
/// `GoRoute.path`; `name` (the enum member name) is what `GoRoute.name`
/// and named navigation (`context.pushNamed`) use. Keeping both on one
/// enum means path and name cannot drift, and switches over routes are
/// exhaustive.
///
/// Top-level routes carry absolute paths (leading `/`). A sub-route
/// carries a relative segment and nests under its parent in the route
/// tree, so its full location is the joined path: a `registration`
/// segment under [login] is reached at `/login/registration`.
enum Routes {
  splash('/splash'),
  onboarding('/onboarding'),

  login('/login'),

  home('/home'),
  profile('/profile');

  const Routes(this.path);

  final String path;
}
