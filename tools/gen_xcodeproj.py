#!/usr/bin/env python3
"""Generate DouDouVideo.xcodeproj (project.pbxproj + shared scheme) from the source tree.

Deterministic IDs so repeated runs produce identical output. Run from repo root:
    python3 tools/gen_xcodeproj.py
"""
import hashlib
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT = "DouDouVideo"
APP = "DouDouVideo"
BUNDLE_ID = "com.doudou.video"
DEPLOYMENT_TARGET = "15.0"
MARKETING_VERSION = "1.0.11"
BUILD_NUMBER = "1"


def uid(name):
    return hashlib.md5(name.encode("utf-8")).hexdigest()[:24].upper()


def scan_swift(rel_dir):
    out = []
    base = os.path.join(ROOT, rel_dir)
    for entry in sorted(os.listdir(base)):
        if entry.endswith(".swift"):
            out.append((entry, rel_dir + "/" + entry))
    return out


def main():
    groups = {
        "App": scan_swift("DouDouVideo/App"),
        "Models": scan_swift("DouDouVideo/Models"),
        "Services": scan_swift("DouDouVideo/Services"),
        "UI": scan_swift("DouDouVideo/UI"),
    }
    swift_files = [f for files in groups.values() for f in files]

    # IDs
    id_main_group = uid("mainGroup")
    id_source_group = uid("group:DouDouVideo")
    id_products_group = uid("group:Products")
    id_target = uid("target:DouDouVideo")
    id_project = uid("project")
    id_product_ref = uid("product:DouDouVideo.app")
    id_assets_ref = uid("fileref:Assets.xcassets")
    id_assets_build = uid("buildfile:Assets.xcassets")
    id_info_ref = uid("fileref:Info.plist")
    id_sources_phase = uid("phase:Sources")
    id_frameworks_phase = uid("phase:Frameworks")
    id_resources_phase = uid("phase:Resources")
    id_project_cfg_list = uid("cfglist:project")
    id_target_cfg_list = uid("cfglist:target")
    id_proj_debug = uid("cfg:project:Debug")
    id_proj_release = uid("cfg:project:Release")
    id_target_debug = uid("cfg:target:Debug")
    id_target_release = uid("cfg:target:Release")

    lines = []
    w = lines.append

    w("// !$*UTF8*$!")
    w("{")
    w("\tarchiveVersion = 1;")
    w("\tclasses = {")
    w("\t};")
    w("\tobjectVersion = 56;")
    w("\tobjects = {")
    w("")

    # PBXBuildFile
    w("/* Begin PBXBuildFile section */")
    for name, rel in swift_files:
        bid = uid("buildfile:" + rel)
        fid = uid("fileref:" + rel)
        w("\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };" % (bid, name, fid, name))
    w("\t\t%s /* Assets.xcassets in Resources */ = {isa = PBXBuildFile; fileRef = %s /* Assets.xcassets */; };" % (id_assets_build, id_assets_ref))
    w("/* End PBXBuildFile section */")
    w("")

    # PBXFileReference
    w("/* Begin PBXFileReference section */")
    for name, rel in swift_files:
        fid = uid("fileref:" + rel)
        w('\t\t%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = %s; sourceTree = "<group>"; };' % (fid, name, name))
    w('\t\t%s /* Assets.xcassets */ = {isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; };' % id_assets_ref)
    w('\t\t%s /* Info.plist */ = {isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; };' % id_info_ref)
    w('\t\t%s /* DouDouVideo.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = DouDouVideo.app; sourceTree = BUILT_PRODUCTS_DIR; };' % id_product_ref)
    w("/* End PBXFileReference section */")
    w("")

    # PBXFrameworksBuildPhase
    w("/* Begin PBXFrameworksBuildPhase section */")
    w("\t\t%s /* Frameworks */ = {" % id_frameworks_phase)
    w("\t\t\tisa = PBXFrameworksBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
    w("/* End PBXFrameworksBuildPhase section */")
    w("")

    # PBXGroup
    w("/* Begin PBXGroup section */")
    w("\t\t%s = {" % id_main_group)
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    w("\t\t\t\t%s /* DouDouVideo */," % id_source_group)
    w("\t\t\t\t%s /* Products */," % id_products_group)
    w("\t\t\t);")
    w('\t\t\tsourceTree = "<group>";')
    w("\t\t};")

    w("\t\t%s /* DouDouVideo */ = {" % id_source_group)
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    for gname in ["App", "Models", "Services", "UI"]:
        w("\t\t\t\t%s /* %s */," % (uid("group:" + gname), gname))
    w("\t\t\t\t%s /* Assets.xcassets */," % id_assets_ref)
    w("\t\t\t\t%s /* Info.plist */," % id_info_ref)
    w("\t\t\t);")
    w("\t\t\tpath = DouDouVideo;")
    w('\t\t\tsourceTree = "<group>";')
    w("\t\t};")

    for gname, files in groups.items():
        gid = uid("group:" + gname)
        w("\t\t%s /* %s */ = {" % (gid, gname))
        w("\t\t\tisa = PBXGroup;")
        w("\t\t\tchildren = (")
        for name, rel in files:
            w("\t\t\t\t%s /* %s */," % (uid("fileref:" + rel), name))
        w("\t\t\t);")
        w("\t\t\tpath = %s;" % gname)
        w('\t\t\tsourceTree = "<group>";')
        w("\t\t};")

    w("\t\t%s /* Products */ = {" % id_products_group)
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    w("\t\t\t\t%s /* DouDouVideo.app */," % id_product_ref)
    w("\t\t\t);")
    w("\t\t\tname = Products;")
    w('\t\t\tsourceTree = "<group>";')
    w("\t\t};")
    w("/* End PBXGroup section */")
    w("")

    # PBXNativeTarget
    w("/* Begin PBXNativeTarget section */")
    w("\t\t%s /* DouDouVideo */ = {" % id_target)
    w("\t\t\tisa = PBXNativeTarget;")
    w("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget \"DouDouVideo\" */;" % id_target_cfg_list)
    w("\t\t\tbuildPhases = (")
    w("\t\t\t\t%s /* Sources */," % id_sources_phase)
    w("\t\t\t\t%s /* Frameworks */," % id_frameworks_phase)
    w("\t\t\t\t%s /* Resources */," % id_resources_phase)
    w("\t\t\t);")
    w("\t\t\tbuildRules = (")
    w("\t\t\t);")
    w("\t\t\tdependencies = (")
    w("\t\t\t);")
    w("\t\t\tname = DouDouVideo;")
    w("\t\t\tproductName = DouDouVideo;")
    w("\t\t\tproductReference = %s /* DouDouVideo.app */;" % id_product_ref)
    w('\t\t\tproductType = "com.apple.product-type.application";')
    w("\t\t};")
    w("/* End PBXNativeTarget section */")
    w("")

    # PBXProject
    w("/* Begin PBXProject section */")
    w("\t\t%s /* Project object */ = {" % id_project)
    w("\t\t\tisa = PBXProject;")
    w("\t\t\tattributes = {")
    w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
    w("\t\t\t\tLastSwiftUpdateCheck = 1500;")
    w("\t\t\t\tLastUpgradeCheck = 1500;")
    w("\t\t\t\tTargetAttributes = {")
    w("\t\t\t\t\t%s = {" % id_target)
    w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
    w("\t\t\t\t\t};")
    w("\t\t\t\t};")
    w("\t\t\t};")
    w("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXProject \"DouDouVideo\" */;" % id_project_cfg_list)
    w('\t\t\tcompatibilityVersion = "Xcode 14.0";')
    w("\t\t\tdevelopmentRegion = zh-Hans;")
    w("\t\t\thasScannedForEncodings = 0;")
    w("\t\t\tknownRegions = (")
    w("\t\t\t\tzh-Hans,")
    w("\t\t\t\ten,")
    w("\t\t\t\tBase,")
    w("\t\t\t);")
    w("\t\t\tmainGroup = %s;" % id_main_group)
    w("\t\t\tproductRefGroup = %s /* Products */;" % id_products_group)
    w('\t\t\tprojectDirPath = "";')
    w('\t\t\tprojectRoot = "";')
    w("\t\t\ttargets = (")
    w("\t\t\t\t%s /* DouDouVideo */," % id_target)
    w("\t\t\t);")
    w("\t\t};")
    w("/* End PBXProject section */")
    w("")

    # PBXResourcesBuildPhase
    w("/* Begin PBXResourcesBuildPhase section */")
    w("\t\t%s /* Resources */ = {" % id_resources_phase)
    w("\t\t\tisa = PBXResourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    w("\t\t\t\t%s /* Assets.xcassets in Resources */," % id_assets_build)
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
    w("/* End PBXResourcesBuildPhase section */")
    w("")

    # PBXSourcesBuildPhase
    w("/* Begin PBXSourcesBuildPhase section */")
    w("\t\t%s /* Sources */ = {" % id_sources_phase)
    w("\t\t\tisa = PBXSourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    for name, rel in swift_files:
        w("\t\t\t\t%s /* %s in Sources */," % (uid("buildfile:" + rel), name))
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
    w("/* End PBXSourcesBuildPhase section */")
    w("")

    # XCBuildConfiguration
    w("/* Begin XCBuildConfiguration section */")

    common_project = [
        ("ALWAYS_SEARCH_USER_PATHS", "NO"),
        ("CLANG_ENABLE_MODULES", "YES"),
        ("CLANG_ENABLE_OBJC_ARC", "YES"),
        ("COPY_PHASE_STRIP", "NO"),
        ("ENABLE_STRICT_OBJC_MSGSEND", "YES"),
        ("IPHONEOS_DEPLOYMENT_TARGET", DEPLOYMENT_TARGET),
        ("SDKROOT", "iphoneos"),
        ("SWIFT_VERSION", "5.0"),
        ("TARGETED_DEVICE_FAMILY", '"1,2"'),
    ]

    def emit_project_cfg(cid, name, debug):
        w("\t\t%s /* %s */ = {" % (cid, name))
        w("\t\t\tisa = XCBuildConfiguration;")
        w("\t\t\tbuildSettings = {")
        for k, v in common_project:
            w("\t\t\t\t%s = %s;" % (k, v))
        if debug:
            w("\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;")
            w("\t\t\t\tENABLE_TESTABILITY = YES;")
            w("\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;")
            w('\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (')
            w('\t\t\t\t\t"DEBUG=1",')
            w('\t\t\t\t\t"$(inherited)",')
            w('\t\t\t\t);')
            w("\t\t\t\tONLY_ACTIVE_ARCH = YES;")
            w('\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;')
            w('\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";')
        else:
            w('\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";')
            w('\t\t\t\tENABLE_NS_ASSERTIONS = NO;')
            w('\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;')
            w('\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";')
            w("\t\t\t\tVALIDATE_PRODUCT = YES;")
        w("\t\t\t};")
        w("\t\t\tname = %s;" % name)
        w("\t\t};")

    emit_project_cfg(id_proj_debug, "Debug", True)
    emit_project_cfg(id_proj_release, "Release", False)

    def emit_target_cfg(cid, name):
        w("\t\t%s /* %s */ = {" % (cid, name))
        w("\t\t\tisa = XCBuildConfiguration;")
        w("\t\t\tbuildSettings = {")
        w("\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
        w("\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;")
        w("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
        w('\t\t\t\tCURRENT_PROJECT_VERSION = %s;' % BUILD_NUMBER)
        w('\t\t\t\tDEVELOPMENT_TEAM = "";')
        w("\t\t\t\tGENERATE_INFOPLIST_FILE = NO;")
        w("\t\t\t\tINFOPLIST_FILE = DouDouVideo/Info.plist;")
        w("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = %s;" % DEPLOYMENT_TARGET)
        w("\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (")
        w('\t\t\t\t\t"$(inherited)",')
        w('\t\t\t\t\t"@executable_path/Frameworks",')
        w("\t\t\t\t);")
        w('\t\t\t\tMARKETING_VERSION = %s;' % MARKETING_VERSION)
        w("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = %s;" % BUNDLE_ID)
        w('\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";')
        w("\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;")
        w("\t\t\t\tSWIFT_STRICT_CONCURRENCY = minimal;")
        w("\t\t\t\tSWIFT_VERSION = 5.0;")
        w('\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";')
        w("\t\t\t};")
        w("\t\t\tname = %s;" % name)
        w("\t\t};")

    emit_target_cfg(id_target_debug, "Debug")
    emit_target_cfg(id_target_release, "Release")
    w("/* End XCBuildConfiguration section */")
    w("")

    # XCConfigurationList
    w("/* Begin XCConfigurationList section */")
    w('\t\t%s /* Build configuration list for PBXProject "DouDouVideo" */ = {' % id_project_cfg_list)
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w("\t\t\t\t%s /* Debug */," % id_proj_debug)
    w("\t\t\t\t%s /* Release */," % id_proj_release)
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
    w('\t\t%s /* Build configuration list for PBXNativeTarget "DouDouVideo" */ = {' % id_target_cfg_list)
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w("\t\t\t\t%s /* Debug */," % id_target_debug)
    w("\t\t\t\t%s /* Release */," % id_target_release)
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
    w("/* End XCConfigurationList section */")
    w("\t};")
    w("\trootObject = %s /* Project object */;" % id_project)
    w("}")
    w("")

    proj_dir = os.path.join(ROOT, PROJECT + ".xcodeproj")
    os.makedirs(proj_dir, exist_ok=True)
    with open(os.path.join(proj_dir, "project.pbxproj"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))

    scheme_dir = os.path.join(proj_dir, "xcshareddata", "xcschemes")
    os.makedirs(scheme_dir, exist_ok=True)
    scheme = """<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1500"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{target}"
               BuildableName = "DouDouVideo.app"
               BlueprintName = "DouDouVideo"
               ReferencedContainer = "container:DouDouVideo.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target}"
            BuildableName = "DouDouVideo.app"
            BlueprintName = "DouDouVideo"
            ReferencedContainer = "container:DouDouVideo.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target}"
            BuildableName = "DouDouVideo.app"
            BlueprintName = "DouDouVideo"
            ReferencedContainer = "container:DouDouVideo.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
""".replace("{target}", id_target)
    with open(os.path.join(scheme_dir, "DouDouVideo.xcscheme"), "w", encoding="utf-8", newline="\n") as f:
        f.write(scheme)

    print("Generated project.pbxproj with %d swift files, target id %s" % (len(swift_files), id_target))


if __name__ == "__main__":
    main()

