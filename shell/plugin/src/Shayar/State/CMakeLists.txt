qml_module(shayar-state
    URI Shayar.State
    INCLUDE_PREFIX state
    SOURCES
        common.cpp
        rootnodes.cpp
    DEPENDENCIES
        Shayar.Settings
)
target_link_libraries(shayar-state PUBLIC shayar-settings)
