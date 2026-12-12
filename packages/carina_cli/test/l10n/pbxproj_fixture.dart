/// A Runner project trimmed to the five places the wiring writes into.
///
/// `@` stands in for a tab, the way `test_l10n_scripts.py` wrote it, so the
/// indentation survives a copy-paste. The Resources phase keeps the UUID every
/// Flutter template ships with, because the wiring finds the phase by it.
final pbxprojFixture =
    r'''
// !$*UTF8*$!
{
/* Begin PBXBuildFile section */
@@97C146FC1CF9000F007C117D /* Main.storyboard in Resources */ = {isa = PBXBuildFile; fileRef = 97C146FA1CF9000F007C117D /* Main.storyboard */; };
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
@@97C146FA1CF9000F007C117D /* Main.storyboard */ = {isa = PBXFileReference; lastKnownFileType = file.storyboard; name = Main.storyboard; path = Base.lproj/Main.storyboard; sourceTree = "<group>"; };
/* End PBXFileReference section */

/* Begin PBXGroup section */
@@97C146F01CF9000F007C117D /* Runner */ = {
@@@isa = PBXGroup;
@@@children = (
@@@@97C146FA1CF9000F007C117D /* Main.storyboard */,
@@@);
@@@path = Runner;
@@@sourceTree = "<group>";
@@};
/* End PBXGroup section */

/* Begin PBXResourcesBuildPhase section */
@@97C146EC1CF9000F007C117D /* Resources */ = {
@@@isa = PBXResourcesBuildPhase;
@@@buildActionMask = 2147483647;
@@@files = (
@@@@97C146FC1CF9000F007C117D /* Main.storyboard in Resources */,
@@@);
@@@runOnlyForDeploymentPostprocessing = 0;
@@};
/* End PBXResourcesBuildPhase section */

/* Begin PBXVariantGroup section */
/* End PBXVariantGroup section */

/* Begin XCConfigurationList section */
@@97C146E91CF9000F007C117D /* Build configuration list */ = {
@@@isa = XCConfigurationList;
@@@knownRegions = (
@@@@en,
@@@@Base,
@@@);
@@};
/* End XCConfigurationList section */
}
'''
        .replaceAll('@', '\t');
