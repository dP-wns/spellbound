"""Generates Spellbound.xcodeproj/project.pbxproj (deterministic IDs). Run: python3 tools/gen_project.py"""
import hashlib, os
os.chdir(os.path.join(os.path.dirname(__file__), '..'))
def I(name): return hashlib.md5(name.encode()).hexdigest()[:24].upper()
TEAM='YOUR_TEAM_ID'; BASE='com.example.spellbound'
targets=[
 dict(key='app', name='Spellbound', type='com.apple.product-type.application', prod='Spellbound.app', ftype='wrapper.application', bid=BASE, groups=['App','Shared'], ent='Config/Spellbound.entitlements', plist=None),
 dict(key='mon', name='SpellMonitor', type='com.apple.product-type.app-extension', prod='SpellMonitor.appex', ftype='"wrapper.app-extension"', bid=BASE+'.monitor', groups=['Monitor','Shared'], ent='Config/Extension.entitlements', plist='Config/Monitor-Info.plist'),
 dict(key='shd', name='SpellShield', type='com.apple.product-type.app-extension', prod='SpellShield.appex', ftype='"wrapper.app-extension"', bid=BASE+'.shield', groups=['Shield','Shared'], ent='Config/Extension.entitlements', plist='Config/Shield-Info.plist'),
 dict(key='act', name='SpellShieldAction', type='com.apple.product-type.app-extension', prod='SpellShieldAction.appex', ftype='"wrapper.app-extension"', bid=BASE+'.shieldaction', groups=['ShieldAction','Shared'], ent='Config/Extension.entitlements', plist='Config/ShieldAction-Info.plist'),
 dict(key='rep', name='SpellReport', type='com.apple.product-type.extensionkit-extension', prod='SpellReport.appex', ftype='"wrapper.extensionkit-extension"', bid=BASE+'.report', groups=['Report','Shared'], ent='Config/Extension.entitlements', plist='Config/Report-Info.plist', exkit=True),
 dict(key='wid', name='SpellWidget', type='com.apple.product-type.app-extension', prod='SpellWidget.appex', ftype='"wrapper.app-extension"', bid=BASE+'.widget', groups=['Widget','Shared'], ent='Config/Widget.entitlements', plist='Config/Widget-Info.plist'),
]
CFGFILES=['Spellbound.entitlements','Extension.entitlements','Widget.entitlements','Monitor-Info.plist','Shield-Info.plist','ShieldAction-Info.plist','Widget-Info.plist','Report-Info.plist']
P=I('project'); MAIN=I('maingroup'); PRODS=I('products'); CFG=I('configgroup')
groups=['App','Shared','Monitor','Shield','ShieldAction','Widget','Report']
o=[]
o.append('/* Begin PBXBuildFile section */')
for t in targets[1:]:
    o.append(f'\t\t{I("bf"+t["key"])} /* {t["prod"]} in Embed */ = {{isa = PBXBuildFile; fileRef = {I("prod"+t["key"])} /* {t["prod"]} */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};')
o.append('/* End PBXBuildFile section */\n')
o.append('/* Begin PBXContainerItemProxy section */')
for t in targets[1:]:
    o.append(f'\t\t{I("proxy"+t["key"])} /* PBXContainerItemProxy */ = {{\n\t\t\tisa = PBXContainerItemProxy;\n\t\t\tcontainerPortal = {P} /* Project object */;\n\t\t\tproxyType = 1;\n\t\t\tremoteGlobalIDString = {I("target"+t["key"])};\n\t\t\tremoteInfo = {t["name"]};\n\t\t}};')
o.append('/* End PBXContainerItemProxy section */\n')
o.append('/* Begin PBXCopyFilesBuildPhase section */')
files=', '.join(I('bf'+t['key']) for t in targets[1:] if not t.get('exkit'))
o.append(f'\t\t{I("embed")} /* Embed Foundation Extensions */ = {{\n\t\t\tisa = PBXCopyFilesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tdstPath = "";\n\t\t\tdstSubfolderSpec = 13;\n\t\t\tfiles = ({files}, );\n\t\t\tname = "Embed Foundation Extensions";\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};')
xfiles=', '.join(I('bf'+t['key']) for t in targets[1:] if t.get('exkit'))
o.append(f'\t\t{I("embedx")} /* Embed ExtensionKit Extensions */ = {{\n\t\t\tisa = PBXCopyFilesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tdstPath = "$(EXTENSIONS_FOLDER_PATH)";\n\t\t\tdstSubfolderSpec = 16;\n\t\t\tfiles = ({xfiles}, );\n\t\t\tname = "Embed ExtensionKit Extensions";\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};')
o.append('/* End PBXCopyFilesBuildPhase section */\n')
o.append('/* Begin PBXFileReference section */')
for t in targets:
    o.append(f'\t\t{I("prod"+t["key"])} /* {t["prod"]} */ = {{isa = PBXFileReference; explicitFileType = {t["ftype"]}; includeInIndex = 0; path = {t["prod"]}; sourceTree = BUILT_PRODUCTS_DIR; }};')
for f in CFGFILES:
    ft='text.plist.entitlements' if f.endswith('entitlements') else 'text.plist.xml'
    o.append(f'\t\t{I("cfg"+f)} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = {ft}; path = {f}; sourceTree = "<group>"; }};')
o.append('/* End PBXFileReference section */\n')
o.append('/* Begin PBXFileSystemSynchronizedRootGroup section */')
for g in groups:
    o.append(f'\t\t{I("sync"+g)} /* {g} */ = {{isa = PBXFileSystemSynchronizedRootGroup; path = {g}; sourceTree = "<group>"; }};')
o.append('/* End PBXFileSystemSynchronizedRootGroup section */\n')
o.append('/* Begin PBXFrameworksBuildPhase section */')
for t in targets:
    o.append(f'\t\t{I("fw"+t["key"])} /* Frameworks */ = {{\n\t\t\tisa = PBXFrameworksBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};')
o.append('/* End PBXFrameworksBuildPhase section */\n')
o.append('/* Begin PBXGroup section */')
ch=', '.join(f'{I("sync"+g)} /* {g} */' for g in groups)
o.append(f'\t\t{MAIN} = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = ({ch}, {CFG} /* Config */, {PRODS} /* Products */, );\n\t\t\tsourceTree = "<group>";\n\t\t}};')
cf=', '.join(I("cfg"+f) for f in CFGFILES)
o.append(f'\t\t{CFG} /* Config */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = ({cf}, );\n\t\t\tpath = Config;\n\t\t\tsourceTree = "<group>";\n\t\t}};')
pr=', '.join(I("prod"+t["key"]) for t in targets)
o.append(f'\t\t{PRODS} /* Products */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = ({pr}, );\n\t\t\tname = Products;\n\t\t\tsourceTree = "<group>";\n\t\t}};')
o.append('/* End PBXGroup section */\n')
o.append('/* Begin PBXNativeTarget section */')
for t in targets:
    phases=[I("src"+t["key"]),I("fw"+t["key"]),I("res"+t["key"])]
    if t['key']=='app': phases += [I('embed'), I('embedx')]
    deps=', '.join(I('dep'+x['key']) for x in targets[1:]) if t['key']=='app' else ''
    sg=', '.join(I('sync'+g) for g in t['groups'])
    o.append(f'\t\t{I("target"+t["key"])} /* {t["name"]} */ = {{\n\t\t\tisa = PBXNativeTarget;\n\t\t\tbuildConfigurationList = {I("cl"+t["key"])};\n\t\t\tbuildPhases = ({", ".join(phases)}, );\n\t\t\tbuildRules = (\n\t\t\t);\n\t\t\tdependencies = ({deps + ", " if deps else ""});\n\t\t\tfileSystemSynchronizedGroups = ({sg}, );\n\t\t\tname = {t["name"]};\n\t\t\tpackageProductDependencies = (\n\t\t\t);\n\t\t\tproductName = {t["name"]};\n\t\t\tproductReference = {I("prod"+t["key"])};\n\t\t\tproductType = "{t["type"]}";\n\t\t}};')
o.append('/* End PBXNativeTarget section */\n')
ta=''.join(f'\t\t\t\t\t{I("target"+t["key"])} = {{\n\t\t\t\t\t\tCreatedOnToolsVersion = 27.0;\n\t\t\t\t\t}};\n' for t in targets)
tl=', '.join(I("target"+t["key"]) for t in targets)
o.append(f'/* Begin PBXProject section */\n\t\t{P} /* Project object */ = {{\n\t\t\tisa = PBXProject;\n\t\t\tattributes = {{\n\t\t\t\tBuildIndependentTargetsInParallel = 1;\n\t\t\t\tLastSwiftUpdateCheck = 2700;\n\t\t\t\tLastUpgradeCheck = 2700;\n\t\t\t\tTargetAttributes = {{\n{ta}\t\t\t\t}};\n\t\t\t}};\n\t\t\tbuildConfigurationList = {I("clproj")};\n\t\t\tdevelopmentRegion = en;\n\t\t\thasScannedForEncodings = 0;\n\t\t\tknownRegions = (en, Base, ko, );\n\t\t\tmainGroup = {MAIN};\n\t\t\tminimizedProjectReferenceProxies = 1;\n\t\t\tpreferredProjectObjectVersion = 77;\n\t\t\tproductRefGroup = {PRODS} /* Products */;\n\t\t\tprojectDirPath = "";\n\t\t\tprojectRoot = "";\n\t\t\ttargets = ({tl}, );\n\t\t}};\n/* End PBXProject section */\n')
for ph,isa in [('res','PBXResourcesBuildPhase'),('src','PBXSourcesBuildPhase')]:
    o.append(f'/* Begin {isa} section */')
    for t in targets:
        o.append(f'\t\t{I(ph+t["key"])} = {{\n\t\t\tisa = {isa};\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};')
    o.append(f'/* End {isa} section */\n')
o.append('/* Begin PBXTargetDependency section */')
for t in targets[1:]:
    o.append(f'\t\t{I("dep"+t["key"])} /* PBXTargetDependency */ = {{\n\t\t\tisa = PBXTargetDependency;\n\t\t\ttarget = {I("target"+t["key"])} /* {t["name"]} */;\n\t\t\ttargetProxy = {I("proxy"+t["key"])} /* PBXContainerItemProxy */;\n\t\t}};')
o.append('/* End PBXTargetDependency section */\n')
def bs(d): return ''.join(f'\t\t\t\t{k} = {v};\n' for k,v in d.items())
proj_common={'ALWAYS_SEARCH_USER_PATHS':'NO','CLANG_ENABLE_MODULES':'YES','CLANG_ENABLE_OBJC_ARC':'YES','COPY_PHASE_STRIP':'NO','ENABLE_STRICT_OBJC_MSGSEND':'YES','ENABLE_USER_SCRIPT_SANDBOXING':'YES','GCC_C_LANGUAGE_STANDARD':'gnu17','IPHONEOS_DEPLOYMENT_TARGET':'17.0','SDKROOT':'iphoneos','SWIFT_VERSION':'5.0','TARGETED_DEVICE_FAMILY':'1','LOCALIZATION_PREFERS_STRING_CATALOGS':'YES'}
dbg=dict(proj_common, **{'DEBUG_INFORMATION_FORMAT':'dwarf','ENABLE_TESTABILITY':'YES','GCC_OPTIMIZATION_LEVEL':'0','ONLY_ACTIVE_ARCH':'YES','SWIFT_ACTIVE_COMPILATION_CONDITIONS':'"DEBUG $(inherited)"','SWIFT_OPTIMIZATION_LEVEL':'"-Onone"','MTL_ENABLE_DEBUG_INFO':'INCLUDE_SOURCE'})
rel=dict(proj_common, **{'DEBUG_INFORMATION_FORMAT':'"dwarf-with-dsym"','ENABLE_NS_ASSERTIONS':'NO','SWIFT_COMPILATION_MODE':'wholemodule','VALIDATE_PRODUCT':'YES'})
o.append('/* Begin XCBuildConfiguration section */')
o.append(f'\t\t{I("projDebug")} /* Debug */ = {{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{bs(dbg)}\t\t\t}};\n\t\t\tname = Debug;\n\t\t}};')
o.append(f'\t\t{I("projRelease")} /* Release */ = {{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{bs(rel)}\t\t\t}};\n\t\t\tname = Release;\n\t\t}};')
for t in targets:
    s={'CODE_SIGN_ENTITLEMENTS':t['ent'],'CODE_SIGN_STYLE':'Automatic','CURRENT_PROJECT_VERSION':'1','DEVELOPMENT_TEAM':TEAM,'GENERATE_INFOPLIST_FILE':'YES','MARKETING_VERSION':'0.1','PRODUCT_BUNDLE_IDENTIFIER':t['bid'],'PRODUCT_NAME':'"$(TARGET_NAME)"','SWIFT_EMIT_LOC_STRINGS':'YES','INFOPLIST_KEY_CFBundleDisplayName':'Spellbound'}
    if t['key']=='app':
        s.update({'ASSETCATALOG_COMPILER_APPICON_NAME':'AppIcon','ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME':'AccentColor','ENABLE_PREVIEWS':'YES','INFOPLIST_KEY_UIApplicationSceneManifest_Generation':'YES','INFOPLIST_KEY_UILaunchScreen_Generation':'YES','INFOPLIST_KEY_UISupportedInterfaceOrientations':'UIInterfaceOrientationPortrait','INFOPLIST_KEY_UIUserInterfaceStyle':'Light','LD_RUNPATH_SEARCH_PATHS':'("$(inherited)", "@executable_path/Frameworks", )'})
    else:
        s.update({'INFOPLIST_FILE':t['plist'],'LD_RUNPATH_SEARCH_PATHS':'("$(inherited)", "@executable_path/Frameworks", "@executable_path/../../Frameworks", )','SKIP_INSTALL':'YES','APPLICATION_EXTENSION_API_ONLY':'YES'})
    if t['key']=='wid':
        s.update({'ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME':'WidgetBackground'})
    for c in ['Debug','Release']:
        o.append(f'\t\t{I(t["key"]+c)} /* {c} */ = {{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{bs(s)}\t\t\t}};\n\t\t\tname = {c};\n\t\t}};')
o.append('/* End XCBuildConfiguration section */\n')
o.append('/* Begin XCConfigurationList section */')
o.append(f'\t\t{I("clproj")} = {{\n\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = ({I("projDebug")}, {I("projRelease")}, );\n\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;\n\t\t}};')
for t in targets:
    o.append(f'\t\t{I("cl"+t["key"])} = {{\n\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = ({I(t["key"]+"Debug")}, {I(t["key"]+"Release")}, );\n\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;\n\t\t}};')
o.append('/* End XCConfigurationList section */')
out='// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 77;\n\tobjects = {\n\n'+'\n'.join(o)+f'\n\t}};\n\trootObject = {P} /* Project object */;\n}}\n'
open('Spellbound.xcodeproj/project.pbxproj','w').write(out)
print('project written:', ', '.join(t['name'] for t in targets))
