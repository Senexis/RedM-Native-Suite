-- The suite's development dependencies, pinned. Install them with
--   luarocks install --only-deps native-shop-dev-1.rockspec
-- The resources run in RedM and are not a rock: nothing here is built.
rockspec_format = "3.0"
package = "native-shop"
version = "dev-1"

source = {
    url = "git+https://github.com/Senexis/RedM-Native-Suite.git",
}

description = {
    summary = "Development dependencies of the Native Suite suite of RedM resources.",
    homepage = "https://github.com/Senexis/RedM-Native-Suite",
    license = "GPL-3.0",
}

-- The test runner, tests/run.lua, runs the tests with luaunit
dependencies = {
    "lua >= 5.4, < 5.5",
    "luaunit == 3.5-1",
}

build = {
    type = "builtin",
    modules = {},
}
