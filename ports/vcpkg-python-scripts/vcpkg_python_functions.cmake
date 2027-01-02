set(ENV{SETUPTOOLS_SCM_PRETEND_VERSION} "${VERSION}")
set(ENV{PDM_BUILD_SCM_VERSION} "${VERSION}")

set(Z_VCPKG_PYTHON_SCRIPTS_DIR "${CMAKE_CURRENT_LIST_DIR}")
set(z_vcpkg_python_func_python "${PYTHON3}")
# Ports may build with the host interpreter, but the import test loads target binaries, so it needs the target one.
# PYTHON3 can't be used: when another port config acquired a Python first, find_program keeps that one.
find_program(z_vcpkg_python_test_python NAMES python${PYTHON3_VERSION_MAJOR}.${PYTHON3_VERSION_MINOR} python${PYTHON3_VERSION_MAJOR} python PATHS "${CURRENT_INSTALLED_DIR}/tools/python3" NO_DEFAULT_PATH)

function(vcpkg_from_pythonhosted)
  cmake_parse_arguments(
    PARSE_ARGV 0
    "arg"
    ""
    "OUT_SOURCE_PATH;PACKAGE_NAME;VERSION;SHA512;FILENAME"
    "PATCHES")

  if(DEFINED arg_UNPARSED_ARGUMENTS)
    message(WARNING "vcpkg_from_pythonhosted was passed extra arguments: ${arg_UNPARSED_ARGUMENTS}")
  endif()

  if(NOT DEFINED arg_OUT_SOURCE_PATH)
      message(FATAL_ERROR "OUT_SOURCE_PATH must be specified.")
  endif()
  if(NOT DEFINED arg_PACKAGE_NAME)
    message(FATAL_ERROR "PACKAGE_NAME must be specified.")
  endif()
  if(NOT DEFINED arg_VERSION)
    message(FATAL_ERROR "VERSION must be specified.")
  endif()
  if(NOT DEFINED arg_FILENAME)
    set(arg_FILENAME "${arg_PACKAGE_NAME}")
  endif()
  
  string(SUBSTRING "${arg_PACKAGE_NAME}" 0 1 _PACKAGE_PREFIX)
  vcpkg_download_distfile(ARCHIVE
    URLS "https://files.pythonhosted.org/packages/source/${_PACKAGE_PREFIX}/${arg_PACKAGE_NAME}/${arg_FILENAME}-${arg_VERSION}.tar.gz"
    FILENAME "${arg_PACKAGE_NAME}-${arg_VERSION}.tar.gz"
    SHA512 ${arg_SHA512}
  )

  vcpkg_extract_source_archive_ex(
    OUT_SOURCE_PATH SOURCE_PATH
    ARCHIVE ${ARCHIVE}
    PATCHES ${arg_PATCHES}
  )

  set("${arg_OUT_SOURCE_PATH}" "${SOURCE_PATH}" PARENT_SCOPE)
endfunction()

# Returns the qmake to pass to sipbuild (--qmake). Normally that is the installed target qmake. When cross-compiling
# the target qmake is not installed (Qt's qmake/moc/... come from the host tree), so generate a wrapper which runs the
# host qmake against the target Qt, the same way vcpkg_qmake_configure does (-qtconf).
function(vcpkg_python_get_qmake out_var)
  set(target_qmake "${CURRENT_INSTALLED_DIR}/tools/Qt6/bin/qmake${VCPKG_TARGET_EXECUTABLE_SUFFIX}")
  if(EXISTS "${target_qmake}")
    set("${out_var}" "${target_qmake}" PARENT_SCOPE)
    return()
  endif()
  set(host_qmake "${CURRENT_HOST_INSTALLED_DIR}/tools/Qt6/bin/qmake${VCPKG_HOST_EXECUTABLE_SUFFIX}")
  set(qt_conf_template "${CURRENT_INSTALLED_DIR}/tools/Qt6/qt_release.conf")
  if(NOT VCPKG_CROSSCOMPILING OR NOT EXISTS "${host_qmake}" OR NOT EXISTS "${qt_conf_template}")
    message(FATAL_ERROR "No usable qmake: '${target_qmake}' is missing and a host qmake wrapper cannot be generated.")
  endif()
  set(wrapper_dir "${CURRENT_BUILDTREES_DIR}/${TARGET_TRIPLET}-qmake")
  file(MAKE_DIRECTORY "${wrapper_dir}")
  configure_file("${qt_conf_template}" "${wrapper_dir}/qt.conf")
  if(CMAKE_HOST_WIN32)
    file(TO_NATIVE_PATH "${host_qmake}" host_qmake_native)
    file(TO_NATIVE_PATH "${wrapper_dir}/qt.conf" qt_conf_native)
    file(WRITE "${wrapper_dir}/qmake.bat" "@\"${host_qmake_native}\" -qtconf \"${qt_conf_native}\" %*\r\n")
    set(wrapper "${wrapper_dir}/qmake.bat")
  else()
    file(WRITE "${wrapper_dir}/qmake" "#!/bin/sh\nexec \"${host_qmake}\" -qtconf \"${wrapper_dir}/qt.conf\" \"$@\"\n")
    file(CHMOD "${wrapper_dir}/qmake" PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
    set(wrapper "${wrapper_dir}/qmake")
  endif()
  # The spec doesn't always tell that this is a cross build (e.g. win32-msvc for x64 and arm64), so tell
  # pyqt-builder: the configuration test programs can't be run (py-pyqt-builder's cross-config-tests.patch).
  set(ENV{VCPKG_PYQTBUILD_CROSS_COMPILING} 1)
  set("${out_var}" "${wrapper}" PARENT_SCOPE)
endfunction()

function(vcpkg_python_build_wheel)
  cmake_parse_arguments(
    PARSE_ARGV 0
    "arg"
    ""
    "SOURCE_PATH;OUTPUT_WHEEL"
    "OPTIONS;ENVIRONMENT"
  )

  # These are common variables used by python backends
  set(ENV{SETUPTOOLS_SCM_PRETEND_VERSION} "${VERSION}")
  set(ENV{PDM_BUILD_SCM_VERSION} "${VERSION}")

  set(build_ops "${arg_OPTIONS}")

  set(z_vcpkg_wheeldir "${CURRENT_PACKAGES_DIR}/wheels")

  file(MAKE_DIRECTORY "${z_vcpkg_wheeldir}")

  message(STATUS "Building python wheel!")

   list(JOIN arg_ENVIRONMENT " " env)
  if(CMAKE_HOST_WIN32)
    set(env "")
    set(env_backup_vars "")
    foreach(envvarline IN LISTS arg_ENVIRONMENT)
      if(envvarline MATCHES "([^=]+)=(.+)")
        list(APPEND env_backup_vars "${CMAKE_MATCH_1}")
        if(DEFINED ENV{${CMAKE_MATCH_1}})
          set(env_bak_${CMAKE_MATCH_1} "$ENV{${CMAKE_MATCH_1}}")
        endif()
        set(ENV{${CMAKE_MATCH_1}} "${CMAKE_MATCH_2}")
      else()
        message(FATAL_ERROR "'${envvarline}' is not a valid line for setting an environment variable!")
      endif()
    endforeach()
  endif()

  vcpkg_backup_env_variables(VARS PYTHONPATH)
  if(VCPKG_CROSSCOMPILING AND NOT CURRENT_HOST_INSTALLED_DIR STREQUAL CURRENT_INSTALLED_DIR
     AND z_vcpkg_python_func_python STREQUAL z_vcpkg_python_test_python)
    # The host site-packages on PYTHONPATH come before the interpreter's own. Build tools with compiled modules
    # (e.g. Cython) only load in the target interpreter from the target tree, so ports list them as target dependencies too.
    vcpkg_host_path_list(PREPEND ENV{PYTHONPATH} "${CURRENT_INSTALLED_DIR}/${PYTHON3_SITE}")
  endif()

  vcpkg_execute_required_process(
    COMMAND ${env} "${z_vcpkg_python_func_python}" -m gpep517 build-wheel --wheel-dir "${z_vcpkg_wheeldir}" --output-fd 1 ${build_ops}
    LOGNAME "python-build-${TARGET_TRIPLET}"
    WORKING_DIRECTORY "${arg_SOURCE_PATH}"
  )

  vcpkg_restore_env_variables(VARS PYTHONPATH)
  foreach(env_var IN LISTS env_backup_vars)
    if(DEFINED env_bak_${env_var})
      set(ENV{${env_var}} "${env_bak_${env_var}}")
    else()
      unset(ENV{${env_var}})
    endif()
  endforeach()

  message(STATUS "Finished building python wheel!")

  file(GLOB WHEEL "${z_vcpkg_wheeldir}/*.whl")

  set(${arg_OUTPUT_WHEEL} "${WHEEL}" PARENT_SCOPE)
endfunction()

function(vcpkg_python_install_wheel)
  cmake_parse_arguments(
    PARSE_ARGV 0
    "arg"
    ""
    "WHEEL"
    ""
  )

  set(build_ops "")

  set(install_prefix "${CURRENT_INSTALLED_DIR}")
  if(VCPKG_TARGET_IS_WINDOWS)
    string(APPEND install_prefix "/tools/python3")
  endif()

  message(STATUS "Installing python wheel:'${arg_WHEEL}'")
  vcpkg_execute_required_process(COMMAND "${z_vcpkg_python_func_python}" -m installer 
    --prefix "${install_prefix}" 
    --destdir "${CURRENT_PACKAGES_DIR}" "${arg_WHEEL}"
    LOGNAME "python-installer-${TARGET_TRIPLET}"
    WORKING_DIRECTORY "${CURRENT_BUILDTREES_DIR}"
  )
  message(STATUS "Finished installing python wheel!")

  cmake_path(GET CURRENT_INSTALLED_DIR ROOT_NAME rootName)
  cmake_path(GET CURRENT_INSTALLED_DIR ROOT_DIRECTORY rootDir)
  cmake_path(GET CURRENT_INSTALLED_DIR STEM fullStem)
  string(REPLACE "${rootName}/" "/" without_drive_letter_installed ${CURRENT_INSTALLED_DIR})

  string(REPLACE "/" ";" path_list "${without_drive_letter_installed}")
  list(GET path_list 1 path_to_delete)

  if(NOT EXISTS "${CURRENT_PACKAGES_DIR}/tools" AND EXISTS "${CURRENT_PACKAGES_DIR}${without_drive_letter_installed}/tools")
    file(RENAME "${CURRENT_PACKAGES_DIR}${without_drive_letter_installed}/tools" "${CURRENT_PACKAGES_DIR}/tools")
  else()
    file(COPY "${CURRENT_PACKAGES_DIR}${without_drive_letter_installed}/" DESTINATION "${CURRENT_PACKAGES_DIR}/")
  endif()
  file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/${path_to_delete}")
endfunction()

function(vcpkg_python_build_and_install_wheel)
  cmake_parse_arguments(
    PARSE_ARGV 0
    "arg"
    ""
    "SOURCE_PATH"
    "OPTIONS;ENVIRONMENT"
  )
  vcpkg_python_build_wheel(
    OUTPUT_WHEEL wheel
    ENVIRONMENT ${arg_ENVIORNMENT}
    SOURCE_PATH "${arg_SOURCE_PATH}"
    OPTIONS ${arg_OPTIONS}
  )
  vcpkg_python_install_wheel(
    WHEEL "${wheel}"
  )
endfunction()

# Windows cross builds (see vcpkg-port-config.cmake): a venv of the host interpreter which builds extension
# modules for the target. It carries the target headers and import library where setuptools/meson look for
# them, reports the target platform and extension suffix (windows_cross_sitecustomize.py.in), and makes
# setuptools use the compiler from vcpkg's environment.
function(z_vcpkg_python_setup_windows_cross_python out_python)
  if(VCPKG_TARGET_ARCHITECTURE STREQUAL "arm64")
    set(platform "win-arm64")
    set(pcbuild_arch "arm64")
  elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x64")
    set(platform "win-amd64")
    set(pcbuild_arch "amd64")
  elseif(VCPKG_TARGET_ARCHITECTURE STREQUAL "x86")
    set(platform "win32")
    set(pcbuild_arch "win32")
  else()
    message(FATAL_ERROR "Unsupported target architecture for Windows Python cross builds: ${VCPKG_TARGET_ARCHITECTURE}")
  endif()
  string(REPLACE "-" "_" platform_tag "${platform}")
  set(z_vcpkg_python_target_platform "${platform}")
  set(z_vcpkg_python_target_ext_suffix ".cp${PYTHON3_VERSION_MAJOR}${PYTHON3_VERSION_MINOR}-${platform_tag}.pyd")

  set(python_home "${CURRENT_HOST_INSTALLED_DIR}/tools/python3")
  set(venv "${CURRENT_BUILDTREES_DIR}/python-cross-${TARGET_TRIPLET}")
  # pythonXY.lib, and python3.lib for the stable ABI
  set(python_lib
    "${CURRENT_INSTALLED_DIR}/lib/python${PYTHON3_VERSION_MAJOR}${PYTHON3_VERSION_MINOR}.lib"
    "${CURRENT_INSTALLED_DIR}/lib/python${PYTHON3_VERSION_MAJOR}.lib"
  )

  file(REMOVE_RECURSE "${venv}")
  # A venv launcher can't find the DLLs next to the base interpreter, so copy the interpreter (as vcpkg-get-python)
  file(GLOB python_files LIST_DIRECTORIES false "${python_home}/*")
  file(COPY ${python_files} DESTINATION "${venv}/Scripts")
  if(EXISTS "${python_home}/DLLs")
    file(COPY "${python_home}/DLLs/" DESTINATION "${venv}/DLLs")
  endif()
  file(WRITE "${venv}/pyvenv.cfg"
    "home = ${python_home}\n"
    "include-system-site-packages = false\n"
    "version = ${PYTHON3_VERSION}\n"
  )
  configure_file("${Z_VCPKG_PYTHON_SCRIPTS_DIR}/windows_cross_sitecustomize.py.in" "${venv}/Lib/site-packages/sitecustomize.py" @ONLY)

  # setuptools: <venv>/include is added to the include path; <venv>/libs and <venv>/PCbuild/<arch> to the library path
  file(COPY "${CURRENT_INSTALLED_DIR}/${PYTHON3_INCLUDE}/" DESTINATION "${venv}/include")
  foreach(lib IN LISTS python_lib)
    if(EXISTS "${lib}")
      file(COPY "${lib}" DESTINATION "${venv}/libs")
      file(COPY "${lib}" DESTINATION "${venv}/PCbuild/${pcbuild_arch}")
    endif()
  endforeach()

  # Use the compiler of the vcpkg build environment instead of letting setuptools search a VS installation
  set(ENV{DISTUTILS_USE_SDK} 1)
  set(ENV{MSSdk} 1)
  set(ENV{VSCMD_ARG_TGT_ARCH} "${VCPKG_TARGET_ARCHITECTURE}")
  set(ENV{SETUPTOOLS_EXT_SUFFIX} "${z_vcpkg_python_target_ext_suffix}")
  # scikit-build-core looks for the import library next to the base (host) python, or via DIST_EXTRA_CONFIG.
  # DIST_EXTRA_CONFIG is read by setuptools too, where it would replace the include and library dirs of ports.
  set(ENV{SKBUILD_CMAKE_DEFINE}
    "Python_LIBRARY=${venv}/libs/python${PYTHON3_VERSION_MAJOR}${PYTHON3_VERSION_MINOR}.lib;Python_SABI_LIBRARY=${venv}/libs/python${PYTHON3_VERSION_MAJOR}.lib"
  )

  message(STATUS "Using host python3 to build python modules for ${platform}")
  set(${out_python} "${venv}/Scripts/python.exe" PARENT_SCOPE)
endfunction()

function(vcpkg_python_test_import)
  cmake_parse_arguments(
    PARSE_ARGV 0
    "arg"
    ""
    "MODULE"
    ""
  )

  if(VCPKG_PYTHON3_WINDOWS_CROSS)
    execute_process(COMMAND "${z_vcpkg_python_test_python}" -c "" RESULT_VARIABLE target_python_runs OUTPUT_QUIET ERROR_QUIET)
    if(NOT target_python_runs STREQUAL "0")
      message(STATUS "Skipping import test of ${arg_MODULE}: the ${VCPKG_TARGET_ARCHITECTURE} python cannot run on this machine")
      return()
    endif()
  endif()

  message(STATUS "Testing package!")

  set(RELATIVE_SITE_PACKAGES_DIR "${PYTHON3_SITEPACKAGES}")
  cmake_path(RELATIVE_PATH RELATIVE_SITE_PACKAGES_DIR BASE_DIRECTORY "${CURRENT_INSTALLED_DIR}")

  set(INSTALLED_DLL_DIR "${CURRENT_INSTALLED_DIR}/bin")
  set(PACKAGE_DLL_DIR "${CURRENT_PACKAGES_DIR}/bin")
  set(PACKAGE_SITE_PACKAGES_DIR "${CURRENT_PACKAGES_DIR}/${RELATIVE_SITE_PACKAGES_DIR}")
  configure_file("${CURRENT_HOST_INSTALLED_DIR}/share/vcpkg-python-scripts/import_test.py.in" "${CURRENT_BUILDTREES_DIR}/import_test.py" @ONLY)

  vcpkg_backup_env_variables(VARS DYLD_LIBRARY_PATH LD_LIBRARY_PATH PYTHONPATH)
  if(VCPKG_CROSSCOMPILING AND NOT CURRENT_HOST_INSTALLED_DIR STREQUAL CURRENT_INSTALLED_DIR)
    # Host packages (e.g. an arm64 numpy, see vcpkg-port-config.cmake) must not shadow the target ones
    unset(ENV{PYTHONPATH})
  endif()
  # The module under test may depend on shared libraries from other ports,
  # which live in CURRENT_INSTALLED_DIR/lib, not just this port's own
  # CURRENT_PACKAGES_DIR/lib. Add both so the dynamic loader can resolve
  # transitive deps (e.g. gdal's _gdal.so needs libqhull_r.so from qhull).
  if(VCPKG_TARGET_IS_OSX)
    set(ENV{DYLD_LIBRARY_PATH} "${CURRENT_PACKAGES_DIR}/lib:${CURRENT_INSTALLED_DIR}/lib")
  elseif(VCPKG_TARGET_IS_LINUX)
    set(ENV{LD_LIBRARY_PATH} "${CURRENT_PACKAGES_DIR}/lib:${CURRENT_INSTALLED_DIR}/lib")
  endif()

  vcpkg_execute_required_process(COMMAND "${z_vcpkg_python_test_python}" "${CURRENT_BUILDTREES_DIR}/import_test.py"
    LOGNAME "python-test-import-${TARGET_TRIPLET}"
    WORKING_DIRECTORY "${CURRENT_BUILDTREES_DIR}"
  )
  vcpkg_restore_env_variables(VARS DYLD_LIBRARY_PATH LD_LIBRARY_PATH PYTHONPATH)
  message(STATUS "Finished testing package!")
endfunction()

function(vcpkg_fixup_shebang script)
  cmake_parse_arguments(
    PARSE_ARGV 0
    "arg"
    ""
    "SCRIPT;MODULE"
    ""
  )
  if(VCPKG_TARGET_IS_WINDOWS)    
    # On Windows the entry points are created as executables with a hardcoded absolute path to python, this is not portable.
    # Ideally this path should be relative to the executable, how this can be done needs more investigation.
    # What we do here is, creating a wrapper .bat file that calls python with the main entry point as an alternative to the exe (the exe is still present!)
    # Conda patches the exe itself during installation, vcpkg doesn't execute any logic during installation, so this is not possible.
    set(WRAPPER_BAT "${CURRENT_PACKAGES_DIR}/tools/python3/Scripts/${arg_SCRIPT}.bat")
    file(WRITE "${WRAPPER_BAT}" "@echo off\n")
    file(APPEND "${WRAPPER_BAT}" "set SCRIPT_DIR=%~dp0\n\n")
    file(APPEND "${WRAPPER_BAT}" "set PYTHON_EXE=%SCRIPT_DIR%..\\python.exe\n\n")
    file(APPEND "${WRAPPER_BAT}" "\"%PYTHON_EXE%\" -m ${arg_MODULE} %*\n")
  else()
    set(script_path "${CURRENT_PACKAGES_DIR}/bin/${arg_SCRIPT}")
    file(STRINGS "${script_path}" SCRIPT_FILE_LINES)

    # Extract the first line (shebang)
    list(POP_FRONT SCRIPT_FILE_LINES first_line)

    # Check if the first line is a shebang
    string(FIND "${first_line}" "#!" shebang_pos)
    if (NOT shebang_pos EQUAL 0)
      message(FATAL_ERROR "No shebang found in the first line of ${script_path}")
    endif()

    # Extract the interpreter path by removing the shebang `#!` part
    string(REGEX REPLACE "^#!" "" interpreter_path "${first_line}")

    # Replace the prefix from `CURRENT_INSTALLED_DIR` with `CURRENT_PACKAGES_DIR`
    string(REPLACE "${CURRENT_INSTALLED_DIR}" "${CURRENT_PACKAGES_DIR}" new_interpreter_path "${interpreter_path}")

    get_filename_component(script_dir "${script_path}" DIRECTORY)
    # Calculate the relative path from the script location to the new interpreter location
    file(RELATIVE_PATH relative_interpreter_path "${script_dir}" "${new_interpreter_path}")

    # Construct the new relative shebang
    set(new_shebang "#!/bin/sh\n\"exec\" \"`dirname $0`/${relative_interpreter_path}\" \"$0\" \"$@\"")

    # Rebuild the file content with the new shebang as the first line
    set(new_script_content "${new_shebang}\n")

    # Loop through remaining lines and append them to the new content
    while (SCRIPT_FILE_LINES)
      list(POP_FRONT SCRIPT_FILE_LINES line)
      set(new_script_content "${new_script_content}${line}\n")
    endwhile()

    # Write the modified content back to the script file
    file(WRITE "${script_path}" "${new_script_content}")
  endif()
endfunction()
