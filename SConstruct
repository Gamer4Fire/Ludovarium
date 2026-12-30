env = SConscript("deps/godot-cpp/SConstruct", {"api_version":"4.8"})
Default(env.SharedLibrary("game/bin/world.dll", Glob("engine/*.cpp")))
