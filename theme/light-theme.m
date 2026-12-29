// Light theme for Logic Pro, loaded with DYLD_INSERT_LIBRARIES. Changes nothing on disk.
// The launcher app stores surfaceMax, gamma, contrast and tint in the SETTINGS_DOMAIN
// preferences. The environment variables LP_SURFACE_MAX, LP_GAMMA, LP_CONTRAST and LP_TINT
// override them. A tint is "r,g,b", and it multiplies the mapped grays.
// LP_OUT and LP_DELAY enable the render test.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import <dlfcn.h>
#import <execinfo.h>
#import <mach-o/dyld.h>
#import <mach-o/getsect.h>
#import <mach-o/loader.h>
#import <mach-o/nlist.h>
#import <objc/message.h>
#import <objc/objc-exception.h>
#import <objc/runtime.h>
#import <sys/mman.h>
#import "gray-rule.h"
#import "watercolor.h"
#import "meadow.h"
#import "cordel.h"

#define MAX_RANGES 256
#define ADDRESS_MASK 0x0000ffffffffffffULL
#define MAX_STACK_FRAMES 128
#define MAX_PLUG_IN_RANGES 4
#define GRAY_SPREAD 0.12
#define SHADOW_LIMIT 0.1
#define TINT_SPREAD 0.2
#define OVERLAY_ALPHA_MAX 64
#define SLOT_LIGHTEN 0.55
#define WELL_FADE 0.35
#define NOTE_TEXT_MIN 0.5
#define ACCENT_DARKEN 0.4
// Colored text darkens more at the darker settings, so that it keeps its contrast.
#define ACCENT_SURFACE_POWER 1.5
#define COLOR_MATCH 0.005
#define PLAYHEAD_WHITE 0.3
#define REGION_OUTLINE_DARKEN 0.65
#define DRAW_IMAGE_MAX 256
#define KNOB_IMAGE_SIZE 25
#define VOLUME_IMAGE_HEIGHT 20
#define BUTTON_IMAGE_HEIGHT 23
#define BEVEL_SPREAD_MIN 0.2
#define BLACK_MAX 0.05
#define THUMB_GAIN 2.6
#define TEXT_GAMMA 1.3
#define TEXT_LEVEL_MAX 0.45
#define TEXT_ALPHA_GAMMA 0.45
#define SECONDARY_LABEL_ALPHA 0.72
#define TERTIARY_LABEL_ALPHA 0.5
#define SETTINGS_DOMAIN @SETTINGS_DOMAIN_NAME
#define LOGIC_BUNDLE_ID @"com.apple.logic10"
// The color list cache, one file for each Logic Pro build, below the home folder.
#define COLOR_CACHE_DIR @"Library/Caches/io.github.karlingen.i-see-logic-pro"
// Change this number when the rules for the color list change, so that old caches are not used.
#define COLOR_LIST_VERSION 2
#define ASSETUTIL_PATH @"/usr/bin/assetutil"
#define FIELD_DARK_MAX 0.5
#define PLATTER_ALPHA 0.35
// Paths below this size inside a region are notes and waveforms, which stay sharp.
#define REGION_PAINT_HEIGHT 12
#define REGION_PAINT_WIDTH 4
// The rim where wet paint dries. A clip hides the outer half of each line.
#define RIM_WIDE 7
#define RIM_WIDE_ALPHA 0.3
#define RIM_THIN 2.4
#define RIM_THIN_ALPHA 0.6
// Points per tile, half the pixels of the tile, for a sharp picture on a Retina display.
#define WASH_POINTS 512
#define GRAIN_POINTS 256
// The teeth of a torn region edge, in points, and as a share of the height and the width.
#define TEAR_DEPTH 8
#define TEAR_HEIGHT 0.13
#define TEAR_WIDTH 0.12
#define REGION_ROUND 17
// The longest dry streak at the end of a region, in points and as a share of the width.
#define STREAK_REACH 46
// The dry end and the wet start of a calligraphy stroke, in points at full size.
#define STROKE_TAIL 230
#define STROKE_TAIL_WIDTH 0.5
#define STROKE_PRESS 70
#define STROKE_PRESS_COATS 0.42
#define STROKE_RIM 2.4
#define STROKE_RIM_COATS 0.3
// Logic cuts a region this far outside the visible area. A cut end is not the end of the region.
#define VIEW_MARGIN 100
#define SWATCH_SCALE 0.45
// How strongly waves and notes show among the plants.
#define MEADOW_WAVE 0.30
#define MEADOW_NOTE 0.72
// The loudness that the strokes follow is kept in steps of this many points, for each row of regions.
#define LOUD_STEP 2.0
#define LOUD_SLOTS 4096
#define LOUD_ROWS 48
#define LOUD_NONE INT_MIN
// A change smaller than this many points, or this share of the peak, does not redraw a row.
#define LOUD_CHANGE 1.5
#define LOUD_CHANGE_SHARE 0.12
// A take whose peak is lower than this is quiet throughout, so its strokes stay slim.
#define LOUD_PEAK_MIN 14.0
// A thin strip, such as the one under the playhead, teaches nothing new about a known part.
#define LOUD_STRIP 40
// At most this many redraws of a row for its loudness within this many seconds.
#define LOUD_REDRAWS 6
#define LOUD_REST 3.0
#define SEAL_RED_MIN 1.7
#define STREAK_WIDTH 0.28
// A region outline has few curves. Waveforms have many.
#define REGION_PATH_MAX 24
#define REGION_FILL_ALPHA_MIN 0.9
#define DAB_MEMORY 4
#define DAB_MATCH 3
// A header button is a start, a center and an end piece. Only the center is this wide.
#define BUTTON_CENTER_MIN 10
#define BUTTON_COVERAGE_MIN 0.5
#define BUTTON_CENTER_HALF 6
#define BUTTON_DAB 22.0
#define BUTTON_SEAL 20.0
// Half the thickness of the line of a volume slider, as a share of the image height.
#define STROKE_HALF 0.13
#define TRACE_LINES_MAX 900
#define TRACE_SLOTS 4096
#define TRACE_CALLS_MAX 400000
#define TRACE_FRAMES 9
#define VIEW_LINES_MAX 500
#define HAND_FONT @"PatrickHand-Regular"
#define HAND_FONT_FILE @"PatrickHand.ttf"
#define HAND_SCALE 1.14
// Small print, such as the numbers of a meter, stays in the system font.
#define HAND_SIZE_MIN 10
#define HAND_SIZE_MAX 40
// Notes and names come right after their region, in the same context.
#define REGION_PASS_SECONDS 0.25
#define LIGHT_MIN 0.55
#define INK_COATS 3.4
#define CATALOG_COATS 1.9
#define HAIRLINE_MAX 1.3
#define ICON_SPREAD_MIN 0.25
#define ICON_MIN 14
#define ICON_COLORED_MIN 0.25
#define HAIRLINE_LENGTH 50
#define HAIRLINE_ALPHA 0.38
#define GRID_ALPHA 0.2
// How much of the color of a folder stays in the paper behind its tracks.
#define FOLDER_TINT 0.22
#define FOLDER_SPREAD 0.022
#define GHOST_ALPHA 0.4
// Smaller windows, such as most plug-ins and dialogs, get no paper.
#define PAPER_WINDOW_WIDTH 700
#define PAPER_WINDOW_HEIGHT 300

// A pale blue, because list text is black in this theme.
static const CGFloat FOCUSED_ROW_COLOR[3] = { 0.72, 0.84, 0.96 };

typedef struct { uintptr_t start; uintptr_t end; } ImageRange;
typedef enum { STYLE_PLAIN, STYLE_SLOT, STYLE_WELL, STYLE_KNOB, STYLE_THUMB, STYLE_WHITE, STYLE_BUTTON, STYLE_STROKE, STYLE_DROP, STYLE_ICON } ImageStyle;

static ImageRange logicRanges[MAX_RANGES];
// The Logic Pro bundle path with a slash at the end. The app can have any file name.
static char logicBundlePrefix[PATH_MAX];
static volatile int logicRangeCount = 0;
// The plug-in interface frameworks, see isPlugInPath.
static ImageRange plugInRanges[MAX_PLUG_IN_RANGES];
static volatile int plugInRangeCount = 0;
static double grayGamma = 0.75;
static double surfaceMax = 1;
// The contrast that secondary text keeps, see TEXT_CONTRAST_MIN in gray-rule.h.
static double textContrast = TEXT_CONTRAST;
// The classic mode keeps Logic Pro dark and uses the Logic Pro 12 grays, see copyClassicColor.
static BOOL isClassic = NO;
static double accentDarken = ACCENT_DARKEN;
// The color that multiplies each mapped gray. White gives no tint.
static CGFloat tint[3] = { 1, 1, 1 };
static BOOL isTinted = NO;
// The strength of the paint and paper of the Fika look. 0 gives the plain light theme.
static double paintStrength = 0;
// The looks that the launcher offers when there is paint. It stores the number as "look".
enum { LOOK_WATERCOLOR, LOOK_MEADOW, LOOK_CORDEL };
static int paintLook = LOOK_WATERCOLOR;
// The paper behind the tracks. The torn rim of a region gets it if Logic filled the region first.
static const CGFloat TRACK_PAPER[4] = { 0.951, 0.935, 0.894, 1 };
static const double SLIDER_PIGMENT[3] = { 0.86, 0.60, 0.46 };
static const double SEAL_PIGMENT[3] = { 0.85, 0.34, 0.27 };
static const double SLIDER_LINE[3] = { 0.76, 0.70, 0.60 };
static NSAppearance *trueAqua;
static CGColorSpaceRef srgbSpace;
static NSString *outDir;
static int recoloredImages = 0;
static uintptr_t regionDrawStart, regionDrawEnd;
static ImageRange panKnobDraw, arrangeKnobDraw, trackHeaderDraw, textDraw, rulerMarkerDraw, threePartDraw;
static CGColorRef (*fillColorOf)(CGContextRef);

/**
 * Tells if a path is inside a plug-in interface framework. Plug-in displays draw on their own
 * dark background, so their colors stay stock.
 *
 * @param path const char * - a file path
 * @return BOOL - YES for MAPlugInGUI, MAPlugInGUISwift and MAVectorUIKit
 */
static BOOL isPlugInPath(const char *path) {
   return strstr(path, "/MAPlugInGUI") || strstr(path, "/MAVectorUIKit.framework/");
}

/**
 * Points the ColorScheme.dark import of an image at ColorScheme.light. MAContentBrowserUI forces
 * the dark scheme on its SwiftUI views, so the All Filters popover drew a dark material.
 *
 * @param header const struct mach_header * - the image to change
 */
static void rebindDarkScheme(const struct mach_header *header) {
   const void *dark = dlsym(RTLD_DEFAULT, "$s7SwiftUI11ColorSchemeO4darkyA2CmFWC");
   const void *light = dlsym(RTLD_DEFAULT, "$s7SwiftUI11ColorSchemeO5lightyA2CmFWC");
   unsigned long size = 0;
   const void **slots = (const void **)getsectiondata((const struct mach_header_64 *)header, "__DATA_CONST", "__got", &size);
   long pageSize = sysconf(_SC_PAGESIZE);

   if (!dark || !light || !slots) {
      return;
   }
   for (unsigned long i = 0; i < size / sizeof(void *); i++) {
      void *page = (void *)((uintptr_t)&slots[i] & ~(uintptr_t)(pageSize - 1));

      if (slots[i] == dark && mprotect(page, pageSize, PROT_READ | PROT_WRITE) == 0) {
         slots[i] = light;
         mprotect(page, pageSize, PROT_READ);
      }
   }
}

/**
 * Records the __TEXT range of images inside the Logic Pro bundle.
 *
 * @param header const struct mach_header * - the image that was added
 * @param slide intptr_t - the image slide (not used)
 */
static void addImage(const struct mach_header *header, intptr_t slide) {
   Dl_info info;
   const struct load_command *cmd = (const void *)((const struct mach_header_64 *)header + 1);

   if (!dladdr(header, &info) || strncmp(info.dli_fname, logicBundlePrefix, strlen(logicBundlePrefix)) != 0 || logicRangeCount >= MAX_RANGES) {
      return;
   }
   if (strstr(info.dli_fname, "/MAContentBrowserUI.framework/")) {
      rebindDarkScheme(header);
   }

   for (uint32_t i = 0; i < header->ncmds; i++) {
      const struct segment_command_64 *seg = (const void *)cmd;

      if (cmd->cmd == LC_SEGMENT_64 && strcmp(seg->segname, "__TEXT") == 0) {
         ImageRange range = { (uintptr_t)header, (uintptr_t)header + seg->vmsize };
         BOOL isPlugIn = isPlugInPath(info.dli_fname);

         if (isPlugIn && plugInRangeCount < MAX_PLUG_IN_RANGES) {
            plugInRanges[plugInRangeCount] = range;
            plugInRangeCount += 1;
         } else if (!isPlugIn) {
            logicRanges[logicRangeCount] = range;
            logicRangeCount += 1;
         }
         return;
      }
      cmd = (const void *)((const char *)cmd + cmd->cmdsize);
   }
}

// ponytail: linear scan of about 70 ranges per color request, sort if profiling shows a cost
static BOOL isLogicCaller(void *address) {
   uintptr_t pc = (uintptr_t)address & ADDRESS_MASK;

   for (int i = 0; i < logicRangeCount; i++) {
      if (pc >= logicRanges[i].start && pc < logicRanges[i].end) {
         return YES;
      }
   }
   return NO;
}

/**
 * Tells if plug-in interface code is on the call stack. Plug-ins also get colors through
 * shared Logic frameworks, for example asset sets in MACore, so the direct caller is not enough.
 *
 * @return BOOL - YES if a frame is inside a plug-in interface framework
 */
static BOOL isPlugInStack(void) {
   void *frames[MAX_STACK_FRAMES];
   int depth = backtrace(frames, MAX_STACK_FRAMES);

   for (int i = 0; i < depth; i++) {
      uintptr_t pc = (uintptr_t)frames[i] & ADDRESS_MASK;

      for (int j = 0; j < plugInRangeCount; j++) {
         if (pc >= plugInRanges[j].start && pc < plugInRanges[j].end) {
            return YES;
         }
      }
   }
   return NO;
}

// ponytail: one stack walk per color request from Logic (under 1 us at 100 frames), cache by
// caller address if it shows in a profile
static BOOL isMappedCaller(void *address) {
   return isLogicCaller(address) && !isPlugInStack();
}

/**
 * Maps a gray level from the dark theme to the light theme.
 *
 * @param white CGFloat - gray level from 0 to 1
 * @param alpha CGFloat - opacity from 0 to 1
 * @return CGFloat - the new gray level
 */
static CGFloat mapGray(CGFloat white, CGFloat alpha) {
   if (alpha < 1 && white < SHADOW_LIMIT) {
      return white;
   }
   return mapGrayLevel(white, surfaceMax, grayGamma);
}

/**
 * Writes the tinted color of a mapped gray level. Dark levels get almost no tint, so text
 * stays neutral.
 *
 * @param white CGFloat - the mapped gray level
 * @param rgb CGFloat * - the three output components
 */
static void tintGray(CGFloat white, CGFloat *rgb) {
   for (int i = 0; i < 3; i++) {
      rgb[i] = paintStrength > 0 ? inkOnPaper(white, tint[i], i) : white * tint[i];
   }
}

static BOOL isGrayish(CGFloat r, CGFloat g, CGFloat b) {
   return (fmax(r, fmax(g, b)) - fmin(r, fmin(g, b))) < GRAY_SPREAD;
}

// Asset sets give these as literal colors: the pan fill, the input monitoring glyph, and the
// mute and solo glyphs in the intermediate state.
static const CGFloat DARKENED_LITERALS[][3] = { { 83.0 / 255, 215.0 / 255, 105.0 / 255 }, { 1, 0.623, 0.039 }, { 0.3, 1, 1 }, { 1, 0.8, 0 } };

static BOOL isDarkenedLiteral(CGFloat r, CGFloat g, CGFloat b) {
   for (size_t i = 0; i < sizeof(DARKENED_LITERALS) / sizeof(DARKENED_LITERALS[0]); i++) {
      const CGFloat *c = DARKENED_LITERALS[i];

      if (fabs(r - c[0]) < COLOR_MATCH && fabs(g - c[1]) < COLOR_MATCH && fabs(b - c[2]) < COLOR_MATCH) {
         return YES;
      }
   }
   return NO;
}

static IMP origCalWhite, origDevWhite, origWhite, origGenWhite;
static IMP origCalRGB, origDevRGB, origRGB, origSRGB;
static IMP origBlack, origWhiteColor, origDarkGray, origLightGray, origGray;

static char mappedKey, bevelKey, whiteKey, paperKey, dabKey, strokeKey, dropKey, iconKey, iconTriedKey;
static BOOL isOnBevel;
static CGRect coloredBevel;
static NSSet<NSString *> *singleAppearanceNames;
static IMP origCompositeImage, origCatalogImage, origImageDraw, origRepDraw, origBestRep;
static IMP origCGColor, origAppearanceNamed, origAppSetAppearance;
static IMP origTooltipLabel, origTooltipValue, origTooltipRightValue;
static IMP origAdjustDarkText, origSetCaretColor, origSetTypingAttributes;
static IMP origNibDecode, origAppearanceDecode, origHeaderDraw, origToolbarImage, origButtonImage;
static IMP origFontDesign;
static IMP origOrderWindow, origClipBackground, origFieldBackground, origCellBackground, origPlatterLayout;
static NSColor *scaledControlBackground;
static Ivar toolbarOnColor;
static Class notesTextView;

static BOOL isTransportText(NSString *name) {
   BOOL isTransport = [name hasPrefix:@"TransportDisplay"] || [name hasPrefix:@"Colors/TransportDisplay/"];

   if (!isTransport || [name containsString:@"Background"]) {
      return NO;
   }
   return [name containsString:@"Fill"] || [name containsString:@"Label"] || [name containsString:@"Text"];
}

static BOOL isTextLabel(NSString *name) {
   return [name hasPrefix:@"TextLabel"] || [name hasPrefix:@"TextValue"] || [name hasPrefix:@"MixerSlotLabels"]
      || [name isEqualToString:@"MixerTypeAndNumberLabels"] || [name isEqualToString:@"MixerLevelNumbers"];
}

// These accents were chosen for dark surfaces. Peak values share the level meter colors. The
// Browser tag text uses the bright Off colors, for example in the All Filters popover.
static BOOL isAccent(NSString *name) {
   BOOL isTagText = [name hasPrefix:@"ContentBrowserTagColor"] && [name hasSuffix:@"Off"];

   return isTagText || [@[ @"MixerAutomationReadOnDefault", @"MixerLevelmeterGreen", @"MixerLevelmeterYellow", @"MixerKnobFillPan", @"TextLabelRed", @"TextLabelRedLighter", @"PlayheadLineSolo", @"PlayheadLineScore" ] containsObject:name];
}

// Translucent black reads as a recess on a dark surface, and as a heavy block on a light one.
// The Browser tag pills are translucent black too.
static BOOL isWell(NSString *name) {
   BOOL isTagPlatter = [name hasPrefix:@"ContentBrowserTag"] && ([name containsString:@"Platter"] || [name hasSuffix:@"Applied"]);

   return isTagPlatter || [name hasPrefix:@"MixerContainer"] || [@[ @"MixerLevelmeterBackground", @"MixerFaderTrack", @"MixerKnobTrack", @"MixerSliderLevelValueReadout" ] containsObject:name];
}

// The gray mapping makes the selected row darker than the rows around it, and the playhead black.
static CGFloat fixedGray(NSString *name) {
   if ([name isEqualToString:@"TrackHeaderBackgroundSelected"]) {
      return SELECTED_ROW_WHITE * surfaceMax;
   }
   return [name isEqualToString:@"PlayheadLineNormal"] ? PLAYHEAD_WHITE : -1;
}

// These colors are for the bright Piano Roll and Tracks modes, so they are already light. Their
// grays only scale to the lightest gray of the theme.
static BOOL isBrightVariant(NSString *name) {
   return [name hasSuffix:@"_Bright"] || [name hasSuffix:@"BrightColor"];
}

/**
 * Returns a copy of a color mapped for the light theme. Saturated colors do not change.
 *
 * @param color CGColorRef - the original color
 * @param name NSString * - the catalog color name
 * @return CGColorRef - a retained color, or NULL if the color does not change
 */
static CGColorRef copyMappedColor(CGColorRef color, NSString *name) {
   CGColorRef rgb = CGColorCreateCopyByMatchingToColorSpace(srgbSpace, kCGRenderingIntentDefault, color, NULL);
   const CGFloat *c = rgb ? CGColorGetComponents(rgb) : NULL;
   CGColorRef mapped = NULL;

   if (c && CGColorGetNumberOfComponents(rgb) == 4) {
      CGFloat level = (c[0] + c[1] + c[2]) / 3;
      CGFloat spread = fmax(c[0], fmax(c[1], c[2])) - fmin(c[0], fmin(c[1], c[2]));

      if (isBrightVariant(name)) {
         if (spread < GRAY_SPREAD && surfaceMax < 1) {
            CGFloat values[4] = { c[0] * surfaceMax * tint[0], c[1] * surfaceMax * tint[1], c[2] * surfaceMax * tint[2], c[3] };

            mapped = CGColorCreate(srgbSpace, values);
         }
      } else if ([name isEqualToString:@"AlternatingLinesSelectedFocused"]) {
         CGFloat values[4] = { FOCUSED_ROW_COLOR[0] * surfaceMax, FOCUSED_ROW_COLOR[1] * surfaceMax, FOCUSED_ROW_COLOR[2] * surfaceMax, c[3] };

         mapped = CGColorCreate(srgbSpace, values);
      } else if (fixedGray(name) >= 0) {
         CGFloat values[4] = { 0, 0, 0, c[3] };

         tintGray(fixedGray(name), values);

         mapped = CGColorCreate(srgbSpace, values);
      } else if (isAccent(name)) {
         CGFloat values[4] = { c[0] * accentDarken, c[1] * accentDarken, c[2] * accentDarken, c[3] };

         mapped = CGColorCreate(srgbSpace, values);
      } else if (isWell(name)) {
         CGFloat values[4] = { 0, 0, 0, c[3] * WELL_FADE };

         mapped = CGColorCreate(srgbSpace, values);
      } else if (isTransportText(name) && spread < TINT_SPREAD) {
         // Keep the tint and move the level to a dark text value.
         CGFloat shift = fmin(TEXT_LEVEL_MAX, pow(1 - level, TEXT_GAMMA)) - level;
         CGFloat values[4] = { fmax(0, c[0] + shift), fmax(0, c[1] + shift), fmax(0, c[2] + shift), c[3] };

         mapped = CGColorCreate(srgbSpace, values);
      } else if (spread < GRAY_SPREAD) {
         BOOL isText = isTextLabel(name) && level >= FOREGROUND_MIN;
         CGFloat white = isText ? mapTextLevel(level, surfaceMax, grayGamma, textContrast) : mapGray(level, c[3]);
         CGFloat labelAlpha = isTextLabel(name) ? pow(c[3], TEXT_ALPHA_GAMMA) : c[3];
         CGFloat values[4] = { 0, 0, 0, isText ? mapTextAlpha(level, labelAlpha, surfaceMax, grayGamma, textContrast) : labelAlpha };

         tintGray(white, values);
         mapped = CGColorCreate(srgbSpace, values);
      } else if (paintStrength > 0) {
         // Screen colors, such as the blue of an active button, become two coats of paint. White
         // glyphs stay readable on that.
         double rgbIn[3] = { c[0], c[1], c[2] }, pigment[3];
         CGFloat values[4] = { 0, 0, 0, c[3] };

         toPigment(rgbIn, pigment);
         for (int i = 0; i < 3; i++) {
            values[i] = coats(pigment[i], CATALOG_COATS);
         }
         mapped = CGColorCreate(srgbSpace, values);
      }
   }
   if (rgb) {
      CGColorRelease(rgb);
   }
   return mapped;
}

static CGColorRef realCGColor(id named) {
   return ((CGColorRef (*)(id, SEL))origCGColor)(named, @selector(cgColor));
}

/**
 * Returns the Logic Pro 12 color for a Logic Pro 13 color, in the classic mode. Logic Pro 12 drew
 * with the Colors/ names, and Logic Pro 13 still ships them in MAResources with the same values,
 * so the theme reads them from the installed bundle. Other opaque grays follow mapClassicLevel.
 *
 * @param color CGColorRef - the original color
 * @param name NSString * - the catalog color name
 * @return CGColorRef - a retained color, or NULL if the color does not change
 */
static CGColorRef copyClassicColor(CGColorRef color, NSString *name) {
   static NSDictionary<NSString *, NSString *> *classicNames;
   static NSBundle *resources;
   static dispatch_once_t once;
   NSColor *classic;
   CGColorRef rgb, mapped = NULL;

   dispatch_once(&once, ^{
      resources = [NSBundle bundleWithIdentifier:@"com.apple.music.apps.MAResources"];
      classicNames = @{
         @"TrackHeaderBackground": @"Colors/TrackHeader/Background",
         @"TrackHeaderBackgroundSelected": @"Colors/TrackHeader/SelectedBackground",
         @"ArrangeTrackBackground": @"Colors/ArrangeWorkspaceColor",
         @"BackgroundWorkspace": @"Colors/ArrangeWorkspaceColor",
         @"RulerBackground": @"Colors/RulerColor",
         @"GlobalTracksBackground": @"Colors/RulerColor",
         @"BackgroundViewControlbar": @"Colors/PanelHeaderColor",
         @"BackgroundLocalMenubar": @"Colors/PanelHeaderColor",
         // The only black that classic mode changes. The control bar line and the pane dividers use it.
         @"DividerDarkStrong": @"Colors/MainWindow/BackgroundBottomLineGray",
         @"ChannelstripBackground": @"Colors/TrackHeader/Background",
         @"ChannelstripBackgroundSelected": @"Colors/TrackHeader/SelectedBackground",
      };
   });
   classic = classicNames[name] ? [NSColor colorNamed:classicNames[name] bundle:resources] : nil;
   if (classic) {
      return CGColorRetain(classic.CGColor);
   }
   // The transport display keeps its dark LCD look, as in Logic Pro 12. The Colors/ names
   // are the Logic Pro 12 grays, and they also come through this hook from the line above.
   if ([name hasPrefix:@"TransportDisplay"] || [name hasPrefix:@"Colors/"]) {
      return NULL;
   }
   // The Setting buttons of the Mixer have black text in Logic Pro 12.
   if ([name isEqualToString:@"MixerSlotLabelsEmpty"]) {
      return CGColorCreate(srgbSpace, (CGFloat[]){ 0, 0, 0, 0.85 });
   }
   // The empty slots of the Mixer are only a little darker than the strip in Logic Pro 12.
   if ([name isEqualToString:@"MixerContainerBackgroundSoft"]) {
      return CGColorCreate(srgbSpace, (CGFloat[]){ 0, 0, 0, 0.08 });
   }
   rgb = CGColorCreateCopyByMatchingToColorSpace(srgbSpace, kCGRenderingIntentDefault, color, NULL);
   if (rgb && CGColorGetNumberOfComponents(rgb) == 4) {
      const CGFloat *c = CGColorGetComponents(rgb);
      CGFloat level = (c[0] + c[1] + c[2]) / 3;

      if (c[3] >= 1 && isGrayish(c[0], c[1], c[2]) && level < FOREGROUND_MIN) {
         CGFloat shift = mapClassicLevel(level) - level;
         CGFloat values[4] = { c[0] + shift, c[1] + shift, c[2] + shift, 1 };

         mapped = CGColorCreate(srgbSpace, values);
      }
   }
   if (rgb) {
      CGColorRelease(rgb);
   }
   return mapped;
}

/**
 * Returns the mapped color for Logic catalog colors that have one appearance. AppKit and
 * SwiftUI both read catalog colors here. Each color instance is mapped once.
 *
 * @param named id - the CUINamedColor instance
 * @param sel SEL - the cgColor selector
 * @return CGColorRef - the color to draw with
 */
static CGColorRef hookCGColor(id named, SEL sel) {
   id tag = objc_getAssociatedObject(named, &mappedKey);
   CGColorRef mapped;

   if (!tag) {
      tag = [NSNull null];
      NSString *name = [named valueForKey:@"name"];

      if (isClassic || [singleAppearanceNames containsObject:name]) {
         mapped = isClassic ? copyClassicColor(realCGColor(named), name) : copyMappedColor(realCGColor(named), name);
         if (mapped) {
            tag = CFBridgingRelease(mapped);
         }
      }
      objc_setAssociatedObject(named, &mappedKey, tag, OBJC_ASSOCIATION_RETAIN);
   }
   if (tag != [NSNull null]) {
      return (__bridge CGColorRef)tag;
   }
   return realCGColor(named);
}

static NSAppearance *hookAppearanceNamed(id cls, SEL sel, NSAppearanceName name) {
   NSAppearanceName mapped = name;

   if ([name isEqualToString:NSAppearanceNameDarkAqua]) {
      mapped = NSAppearanceNameAqua;
   } else if ([name isEqualToString:NSAppearanceNameVibrantDark]) {
      mapped = NSAppearanceNameVibrantLight;
   }
   return ((NSAppearance *(*)(id, SEL, NSAppearanceName))origAppearanceNamed)(cls, sel, mapped);
}

static void hookAppSetAppearance(id app, SEL sel, NSAppearance *appearance) {
   ((void (*)(id, SEL, NSAppearance *))origAppSetAppearance)(app, sel, trueAqua);
}

static NSColor *tintedColor(id cls, CGFloat white, CGFloat alpha) {
   CGFloat rgb[3];

   tintGray(white, rgb);
   return ((NSColor *(*)(id, SEL, CGFloat, CGFloat, CGFloat, CGFloat))origSRGB)(cls, @selector(colorWithSRGBRed:green:blue:alpha:), rgb[0], rgb[1], rgb[2], alpha);
}

#define WHITE_HOOK(fn, orig) \
   static NSColor *fn(id cls, SEL sel, CGFloat white, CGFloat alpha) { \
      BOOL isLogic = isMappedCaller(__builtin_return_address(0)); \
      CGFloat mapped = isLogic ? mapGray(white, alpha) : white; \
      if (isLogic && isTinted) { \
         return tintedColor(cls, mapped, alpha); \
      } \
      return ((NSColor *(*)(id, SEL, CGFloat, CGFloat))orig)(cls, sel, mapped, alpha); \
   }

#define RGB_HOOK(fn, orig) \
   static NSColor *fn(id cls, SEL sel, CGFloat r, CGFloat g, CGFloat b, CGFloat a) { \
      BOOL isMapped = (isGrayish(r, g, b) || isDarkenedLiteral(r, g, b)) && isMappedCaller(__builtin_return_address(0)); \
      if (isMapped && isGrayish(r, g, b)) { \
         CGFloat rgb[3]; \
         tintGray(mapGray((r + g + b) / 3, a), rgb); \
         r = rgb[0]; \
         g = rgb[1]; \
         b = rgb[2]; \
      } else if (isMapped) { \
         r *= accentDarken; \
         g *= accentDarken; \
         b *= accentDarken; \
      } \
      return ((NSColor *(*)(id, SEL, CGFloat, CGFloat, CGFloat, CGFloat))orig)(cls, sel, r, g, b, a); \
   }

#define NAMED_HOOK(fn, orig, white) \
   static NSColor *fn(id cls, SEL sel) { \
      if (isMappedCaller(__builtin_return_address(0))) { \
         if (isTinted) { \
            return tintedColor(cls, mapGray(white, 1), 1); \
         } \
         return ((NSColor *(*)(id, SEL, CGFloat, CGFloat))origGenWhite)(cls, @selector(colorWithGenericGamma22White:alpha:), mapGray(white, 1), 1); \
      } \
      return ((NSColor *(*)(id, SEL))orig)(cls, sel); \
   }

WHITE_HOOK(hookCalWhite, origCalWhite)
WHITE_HOOK(hookDevWhite, origDevWhite)
WHITE_HOOK(hookWhite, origWhite)
WHITE_HOOK(hookGenWhite, origGenWhite)
RGB_HOOK(hookCalRGB, origCalRGB)
RGB_HOOK(hookDevRGB, origDevRGB)
RGB_HOOK(hookRGB, origRGB)
RGB_HOOK(hookSRGB, origSRGB)
NAMED_HOOK(hookBlack, origBlack, 0)
NAMED_HOOK(hookWhiteColor, origWhiteColor, 1)
NAMED_HOOK(hookDarkGray, origDarkGray, 1.0 / 3)
NAMED_HOOK(hookLightGray, origLightGray, 2.0 / 3)
NAMED_HOOK(hookGray, origGray, 0.5)

static NSColor *hookSecondaryLabel(id cls, SEL sel) {
   return [NSColor colorWithSRGBRed:0 green:0 blue:0 alpha:SECONDARY_LABEL_ALPHA];
}

static NSColor *hookTertiaryLabel(id cls, SEL sel) {
   return [NSColor colorWithSRGBRed:0 green:0 blue:0 alpha:TERTIARY_LABEL_ALPHA];
}

static void freePixels(void *info, const void *data, size_t size) {
   free((void *)data);
}

/**
 * Makes an image from the pixels of the paint engine. The image frees the pixels.
 *
 * @param px uint8_t * - premultiplied RGBA pixels, or NULL
 * @param width size_t - the width in pixels
 * @param height size_t - the height in pixels
 * @return CGImageRef - a retained image, or NULL
 */
static CGImageRef createPaintImage(uint8_t *px, size_t width, size_t height) {
   CGDataProviderRef data = px ? CGDataProviderCreateWithData(NULL, px, width * height * 4, freePixels) : NULL;
   CGImageRef image;

   if (!data) {
      return NULL;
   }
   image = CGImageCreate(width, height, 8, 32, width * 4, srgbSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast, data, NULL, true, kCGRenderingIntentDefault);
   CGDataProviderRelease(data);
   return image;
}

// The functions of the Logic image that draws regions, sorted by address.
typedef struct { uintptr_t start; const char *name; } Symbol;
static Symbol *symbols;
static size_t symbolCount = 0;
static uintptr_t symbolEnd = 0;

static int compareSymbols(const void *a, const void *b) {
   uintptr_t x = ((const Symbol *)a)->start, y = ((const Symbol *)b)->start;

   return x < y ? -1 : x > y;
}

/**
 * Reads the symbol table of a loaded image once. A lookup in the sorted copy is fast enough for
 * drawing code, and dladdr is not.
 *
 * @param header const struct mach_header_64 * - the image
 */
static void loadSymbols(const struct mach_header_64 *header) {
   const struct load_command *command = (const void *)(header + 1);
   const struct segment_command_64 *text = NULL, *edit = NULL;
   const struct symtab_command *table = NULL;
   const struct nlist_64 *entries;
   const char *names;
   uintptr_t slide, base;

   for (uint32_t i = 0; i < header->ncmds; i++) {
      if (command->cmd == LC_SEGMENT_64) {
         const struct segment_command_64 *segment = (const void *)command;

         text = strcmp(segment->segname, SEG_TEXT) == 0 ? segment : text;
         edit = strcmp(segment->segname, SEG_LINKEDIT) == 0 ? segment : edit;
      } else if (command->cmd == LC_SYMTAB) {
         table = (const void *)command;
      }
      command = (const void *)((const char *)command + command->cmdsize);
   }
   if (!text || !edit || !table) {
      return;
   }
   slide = (uintptr_t)header - text->vmaddr;
   base = slide + edit->vmaddr - edit->fileoff;
   entries = (const void *)(base + table->symoff);
   names = (const char *)(base + table->stroff);
   symbols = malloc(table->nsyms * sizeof(Symbol));
   symbolEnd = (uintptr_t)header + text->vmsize;
   for (uint32_t i = 0; symbols && i < table->nsyms; i++) {
      uintptr_t address = slide + entries[i].n_value;

      if (!(entries[i].n_type & N_STAB) && (entries[i].n_type & N_TYPE) == N_SECT && address < symbolEnd) {
         symbols[symbolCount++] = (Symbol){ address, names + entries[i].n_un.n_strx };
      }
   }
   qsort(symbols, symbolCount, sizeof(Symbol), compareSymbols);
}

/**
 * Returns the name of the function that holds an address.
 *
 * @param address uintptr_t - a code address
 * @return const char * - the symbol, or NULL if the address is in another image
 */
static const char *symbolAt(uintptr_t address) {
   size_t low = 0, high = symbolCount;

   if (!symbolCount || address < symbols[0].start || address >= symbolEnd) {
      return NULL;
   }
   while (high - low > 1) {
      size_t middle = (low + high) / 2;

      if (symbols[middle].start <= address) {
         low = middle;
      } else {
         high = middle;
      }
   }
   return symbols[low].name;
}

/**
 * Returns whether one of the nearest Logic functions on the stack has a name.
 *
 * @param part const char * - a part of the name
 * @param reach int - how many Logic functions to look at
 * @return BOOL - YES if one of them has it
 */
static BOOL isCalledBy(const char *part, int reach) {
   void *frames[32];
   int depth = backtrace(frames, 32), found = 0;

   for (int i = 1; i < depth && found < reach; i++) {
      const char *name = symbolAt((uintptr_t)frames[i] & ADDRESS_MASK);

      if (name && strstr(name, part)) {
         return YES;
      }
      found += name != NULL;
   }
   return NO;
}

// Whether the call comes from the code that draws a region, such as its notes and its name.
static BOOL isInRegionCode(void) {
   return isCalledBy("RegionUI", 32);
}

// Notes for the developer, see writeTrace. They hold shapes, sizes, colors and function names of
// drawing calls, and no text or music.
static NSMutableString *traceText;
static int traceLines = 0;

static void __attribute__((format(printf, 1, 2))) trace(const char *format, ...) {
   char line[1200];
   va_list values;

   if (traceLines >= TRACE_LINES_MAX) {
      return;
   }
   va_start(values, format);
   vsnprintf(line, sizeof(line), format, values);
   va_end(values);
   traceText = traceText ?: [NSMutableString string];
   [traceText appendFormat:@"%s\n", line];
   traceLines += 1;
}

/**
 * Notes a drawing call the first time that this code path makes it at this size.
 *
 * @param kind const char * - the drawing call
 * @param size CGSize - the size of the shape
 * @param c const CGFloat * - the color with alpha, or NULL
 */
static void traceDraw(const char *kind, CGSize size, const CGFloat *c) {
   static uint64_t seen[TRACE_SLOTS];
   static int calls = 0;
   void *frames[TRACE_FRAMES + 3];
   uint64_t key = (uint64_t)kind[0] * 31 + (uint64_t)kind[2];
   char names[900] = "";
   int depth;

   if (calls >= TRACE_CALLS_MAX || traceLines >= TRACE_LINES_MAX || !NSThread.isMainThread) {
      return;
   }
   calls += 1;
   depth = backtrace(frames, TRACE_FRAMES + 3);
   for (int i = 2; i < depth; i++) {
      key = key * 1099511628211ULL ^ ((uintptr_t)frames[i] & ADDRESS_MASK);
   }
   key = key * 31 + (uint64_t)(size.width > 40) * 2 + (uint64_t)(size.height > 40) + 1;
   for (uint64_t i = 0; i < 8; i++) {
      uint64_t slot = (key + i) % TRACE_SLOTS;

      if (seen[slot] == key) {
         return;
      }
      if (!seen[slot]) {
         seen[slot] = key;
         break;
      }
   }
   for (int i = 2; i < depth; i++) {
      const char *name = symbolAt((uintptr_t)frames[i] & ADDRESS_MASK);

      if (name) {
         strlcat(names, " < ", sizeof(names));
         strncat(names, name, 90 < sizeof(names) - strlen(names) - 1 ? 90 : sizeof(names) - strlen(names) - 1);
      }
   }
   trace("%s %.1fx%.1f color=%.2f,%.2f,%.2f,%.2f%s", kind, size.width, size.height, c ? c[0] : -1, c ? c[1] : -1, c ? c[2] : -1, c ? c[3] : -1, names);
}

// The region that Logic drew last. Its notes and its name follow in the same context.
static CGContextRef regionContext;
static CFTimeInterval regionTime = 0;
static CGRect regionBox;
// The outline of its dab. Shadows of notes that reach past it are cut off.
static CGPathRef regionShape;
static double regionPigment[3] = { 0.5, 0.5, 0.5 };
// Notes and names are dark. If the ink is switched off, the paint is thicker, so that white shows.
static BOOL isContentDark = YES;
// Parts of the look that fika-switches.txt beside the library can turn off, see readSwitches.
static BOOL usePaper = YES, useNibHand = YES, useInk = YES, useLines = YES;
// Whether the strokes of regions follow the loudness of the sound in them.
static BOOL useSwell = YES;
// Whether the regions in the Tracks area show their names.
static BOOL useNames = NO;
static BOOL isSelectionStrip(CGRect rect);
static BOOL isPanArc(CGSize size);
static void drawPencilBox(CGContextRef ctx, CGRect box);
static BOOL isLightColor(CGColorRef color);

static BOOL isRegionPass(CGContextRef ctx) {
   return ctx == regionContext && CACurrentMediaTime() - regionTime < REGION_PASS_SECONDS;
}

// The ink of notes is a thick coat of the paint of their region, darkened with walnut ink.
static CGColorRef createRegionInk(CGFloat alpha) {
   CGFloat ink[4] = { 0, 0, 0, alpha };

   for (int c = 0; c < 3; c++) {
      ink[c] = coats(regionPigment[c], INK_COATS) * 0.6 + INK[c] * 0.25;
   }

   return CGColorCreate(srgbSpace, ink);
}

/**
 * Returns a tile of paint in a pigment, made once per color.
 *
 * @param pigment const double * - the pigment
 * @param strength double - the number of coats
 * @return CGImageRef - the tile, owned by the cache
 */
static CGImageRef dyedTile(const double *pigment, double strength) {
   static uint8_t *density;
   static NSMutableDictionary<NSNumber *, id> *tiles;
   NSNumber *key = @((lround(pigment[0] * 63) << 18) + (lround(pigment[1] * 63) << 12) + (lround(pigment[2] * 63) << 6) + lround(strength * 20));
   id tile;

   if (!density) {
      density = createDensity();
      tiles = [NSMutableDictionary dictionary];
   }
   tile = tiles[key];
   if (!tile && density) {
      tile = CFBridgingRelease(createPaintImage(createDyedTile(density, pigment, strength), WASH_SIZE, WASH_SIZE));
      tiles[key] = tile;
   }
   return (__bridge CGImageRef)tile;
}

// The outline of the dab that paintDab made last.
static CGPathRef lastShape;

/**
 * Paints a dab of transparent watercolor inside a rectangle. The paint multiplies with the page,
 * so the paper, the bar lines and other dabs show through it.
 *
 * @param ctx CGContextRef - the drawing context
 * @param box CGRect - the rectangle, which the paint never leaves
 * @param pigment const double * - the pigment, see toPigment
 * @param strength double - the number of coats
 * @param rough double - the depth of the uneven edge
 * @param round double - the corner radius
 * @param reach double - the longest dry streak at the right end, or 0
 * @param covered CGPathRef - the flat shape that Logic already drew, or NULL. It becomes paper.
 */
static void paintDab(CGContextRef ctx, CGRect box, const double *pigment, double strength, double rough, double round, double reach, CGPathRef covered) {
   double points[TORN_POINTS_MAX * 2];
   CGRect seen = CGContextGetClipBoundingBox(ctx);
   CGImageRef tile = dyedTile(pigment, strength);
   CGMutablePathRef torn = CGPathCreateMutable();
   CGColorRef color;
   int count = tornOutline(CGRectGetMinX(box), CGRectGetMinY(box), CGRectGetMaxX(box), CGRectGetMaxY(box), CGRectGetMinX(seen), CGRectGetMaxX(seen), rough, round, points);

   CGPathMoveToPoint(torn, NULL, points[0], points[1]);
   for (int i = 1; i < count; i++) {
      CGPathAddLineToPoint(torn, NULL, points[i * 2], points[i * 2 + 1]);
   }
   CGPathCloseSubpath(torn);
   CGContextSaveGState(ctx);
   CGContextSetAlpha(ctx, 1);
   if (covered) {
      color = CGColorCreate(srgbSpace, TRACK_PAPER);
      CGContextSetFillColorWithColor(ctx, color);
      CGContextBeginPath(ctx);
      CGContextAddPath(ctx, covered);
      CGContextFillPath(ctx);
      CGColorRelease(color);
   }
   CGContextBeginPath(ctx);
   CGContextAddPath(ctx, torn);
   CGContextClip(ctx);
   // The dab dries on its own layer, so that the dry streaks can take paint away again.
   CGContextSetBlendMode(ctx, kCGBlendModeMultiply);
   CGContextBeginTransparencyLayerWithRect(ctx, CGRectIntersection(box, seen), NULL);
   if (tile) {
      CGContextDrawTiledImage(ctx, CGRectMake(0, 0, WASH_POINTS, WASH_POINTS), tile);
   }
   CGContextSetBlendMode(ctx, kCGBlendModeMultiply);
   CGContextSetLineDash(ctx, 0, NULL, 0);
   CGContextSetLineJoin(ctx, kCGLineJoinRound);
   for (int i = 0; i < 2; i++) {
      double thick = strength * (i == 0 ? RIM_WIDE_ALPHA : RIM_THIN_ALPHA);
      CGFloat rim[4] = { coats(pigment[0], thick), coats(pigment[1], thick), coats(pigment[2], thick), 1 };

      color = CGColorCreate(srgbSpace, rim);
      CGContextSetStrokeColorWithColor(ctx, color);
      CGContextSetLineWidth(ctx, i == 0 ? RIM_WIDE : RIM_THIN);
      CGContextAddPath(ctx, torn);
      CGContextStrokePath(ctx);
      CGColorRelease(color);
   }
   CGContextSetBlendMode(ctx, kCGBlendModeDestinationOut);
   CGContextSetLineCap(ctx, kCGLineCapRound);
   for (int i = 0; reach > 0 && CGRectGetMaxX(seen) > CGRectGetMaxX(box) - reach && i * STREAK_GAP < box.size.height; i++) {
      Streak streak = dryStreak(i, CGRectGetMinY(box), CGRectGetMaxX(box), reach);

      // Three lines of growing strength give the streak a soft start.
      for (int part = 1; part <= 3; part++) {
         CGFloat lift[4] = { 0, 0, 0, streak.alpha * part / 3 };

         color = CGColorCreate(srgbSpace, lift);
         CGContextSetStrokeColorWithColor(ctx, color);
         CGContextSetLineWidth(ctx, streak.width);
         CGContextMoveToPoint(ctx, CGRectGetMaxX(box) - streak.length / part, streak.y);
         CGContextAddLineToPoint(ctx, CGRectGetMaxX(box), streak.y);
         CGContextStrokePath(ctx);
         CGColorRelease(color);
      }
   }
   CGContextEndTransparencyLayer(ctx);
   CGContextRestoreGState(ctx);
   CGPathRelease(lastShape);
   lastShape = torn;
}

/**
 * Paints one stroke of a calligraphy brush inside a rectangle: a slanted, wet start, hair lines
 * along the body, and an end that runs dry.
 *
 * @param ctx CGContextRef - the drawing context
 * @param box CGRect - the rectangle, which the paint never leaves
 * @param pigment const double * - the pigment, see toPigment
 * @param strength double - the number of coats
 * @param scale double - 1 for a region, less for a small stroke
 * @param hasStart BOOL - NO if the start is out of view
 * @param hasEnd BOOL - NO if the end is out of view
 * @param swell const Swell * - the loudness along the stroke, or NULL for an even stroke
 */
static void paintStroke(CGContextRef ctx, CGRect box, const double *pigment, double strength, double scale, BOOL hasStart, BOOL hasEnd, const Swell *swell) {
   static CGImageRef tails[TAIL_KINDS];
   double points[TORN_POINTS_MAX * 2];
   CGRect seen = CGContextGetClipBoundingBox(ctx);
   CGImageRef tile = dyedTile(pigment, strength);
   CGMutablePathRef shape = CGPathCreateMutable();
   CGFloat rim[4] = { coats(pigment[0], strength * STROKE_RIM_COATS), coats(pigment[1], strength * STROKE_RIM_COATS), coats(pigment[2], strength * STROKE_RIM_COATS), 1 };
   CGColorRef color;
   // In a flipped view the smaller y is at the top. The start leans right at the top.
   int slant = CGContextGetCTM(ctx).d < 0 ? 1 : -1;
   int count = strokeOutline(CGRectGetMinX(box), CGRectGetMinY(box), CGRectGetMaxX(box), CGRectGetMaxY(box), CGRectGetMinX(seen), CGRectGetMaxX(seen), scale, slant, hasStart, hasEnd, swell, points);

   CGPathMoveToPoint(shape, NULL, points[0], points[1]);
   for (int i = 1; i < count; i++) {
      CGPathAddLineToPoint(shape, NULL, points[i * 2], points[i * 2 + 1]);
   }
   CGPathCloseSubpath(shape);
   CGContextSaveGState(ctx);
   CGContextSetAlpha(ctx, 1);
   CGContextBeginPath(ctx);
   CGContextAddPath(ctx, shape);
   CGContextClip(ctx);
   CGContextSetBlendMode(ctx, kCGBlendModeMultiply);
   // The stroke dries on its own layer, so that the dry end can take paint away again.
   CGContextBeginTransparencyLayerWithRect(ctx, CGRectIntersection(box, seen), NULL);
   if (tile) {
      CGContextDrawTiledImage(ctx, CGRectMake(0, CGRectGetMinY(box), WASH_POINTS, WASH_POINTS), tile);
   }
   CGContextSetBlendMode(ctx, kCGBlendModeMultiply);
   if (hasStart) {
      double thick = strength * STROKE_PRESS_COATS;
      CGFloat stops[8] = { coats(pigment[0], thick), coats(pigment[1], thick), coats(pigment[2], thick), 1, 1, 1, 1, 1 };
      CGGradientRef wet = CGGradientCreateWithColorComponents(srgbSpace, stops, NULL, 2);

      CGContextDrawLinearGradient(ctx, wet, CGPointMake(CGRectGetMinX(box), 0), CGPointMake(CGRectGetMinX(box) + STROKE_PRESS * scale, 0), 0);
      CGGradientRelease(wet);
   }
   color = CGColorCreate(srgbSpace, rim);
   CGContextSetStrokeColorWithColor(ctx, color);
   CGContextSetLineDash(ctx, 0, NULL, 0);
   CGContextSetLineJoin(ctx, kCGLineJoinRound);
   CGContextSetLineWidth(ctx, STROKE_RIM * scale);
   CGContextAddPath(ctx, shape);
   CGContextStrokePath(ctx);
   CGColorRelease(color);
   if (hasEnd) {
      // The pattern depends on the row and the end, so that it stays the same in each redraw.
      uint32_t kind = hashCell((int)lround(CGRectGetMinY(box)), (int)lround(CGRectGetWidth(box)), 7) % TAIL_KINDS;
      CGFloat width = fmin(STROKE_TAIL * scale, box.size.width * STROKE_TAIL_WIDTH);

      tails[kind] = tails[kind] ?: createPaintImage(createTail(kind), TAIL_WIDTH, TAIL_HEIGHT);
      CGContextSetBlendMode(ctx, kCGBlendModeDestinationOut);
      if (tails[kind]) {
         CGContextDrawImage(ctx, CGRectMake(CGRectGetMaxX(box) - width, CGRectGetMinY(box), width, box.size.height), tails[kind]);
      }
   }
   CGContextEndTransparencyLayer(ctx);
   CGContextRestoreGState(ctx);
   CGPathRelease(lastShape);
   lastShape = shape;
}

static void countElement(void *info, const CGPathElement *element) {
   *(int *)info += 1;
}

/**
 * Returns whether a path has the size and shape of a region. A fade is a triangle and a
 * waveform has many points, so both fail.
 *
 * @param path CGPathRef - the path
 * @param box CGRect - its bounding box
 * @return BOOL - YES for a filled box, with or without round corners
 */
static BOOL isRegionShape(CGPathRef path, CGRect box) {
   int count = 0;
   CGFloat dx = box.size.width * 0.2, dy = box.size.height * 0.2;

   if (box.size.height < REGION_PAINT_HEIGHT || box.size.width < REGION_PAINT_WIDTH) {
      return NO;
   }
   CGPathApply(path, &count, countElement);
   if (count > REGION_PATH_MAX) {
      return NO;
   }
   for (int i = 0; i < 4; i++) {
      CGPoint corner = CGPointMake(i & 1 ? CGRectGetMinX(box) + dx : CGRectGetMaxX(box) - dx, i & 2 ? CGRectGetMinY(box) + dy : CGRectGetMaxY(box) - dy);

      if (!CGPathContainsPoint(path, NULL, corner, true)) {
         return NO;
      }
   }
   return YES;
}

static double tearOf(CGRect box) {
   return fmin(TEAR_DEPTH, fmin(box.size.height * TEAR_HEIGHT, box.size.width * TEAR_WIDTH));
}

// The loudness of one row of regions. A slot holds the step whose number, modulo the slots, is the
// index, so the steps around the visible part stay known while Logic scrolls.
typedef struct {
   int y;
   uint64_t used;
   float height[LOUD_SLOTS], newHeight[LOUD_SLOTS];
   int step[LOUD_SLOTS], newStep[LOUD_SLOTS];
   double peak;
   BOOL isNotes, isTouched, isLate;
   CGRect box;
   int redraws;
   CFTimeInterval redrawStart;
} LoudRow;

static LoudRow *loudRows[LOUD_ROWS];
static __weak NSView *loudView;
static BOOL isLoudPending;

static inline int loudSlot(int step) {
   return ((step % LOUD_SLOTS) + LOUD_SLOTS) % LOUD_SLOTS;
}

// Finds the row at a height. With canMake, a new row takes the place of the one not used longest.
static LoudRow *loudRowAt(int y, BOOL canMake) {
   static uint64_t uses = 0;
   int oldest = 0;

   for (int i = 0; i < LOUD_ROWS; i++) {
      if (loudRows[i] && loudRows[i]->y == y) {
         loudRows[i]->used = ++uses;
         return loudRows[i];
      }
      if (!loudRows[i] || (loudRows[oldest] && loudRows[i]->used < loudRows[oldest]->used)) {
         oldest = i;
      }
   }
   if (!canMake) {
      return NULL;
   }
   loudRows[oldest] = loudRows[oldest] ?: malloc(sizeof(LoudRow));
   if (loudRows[oldest]) {
      LoudRow *row = loudRows[oldest];

      memset(row, 0, sizeof(LoudRow));
      for (int i = 0; i < LOUD_SLOTS; i++) {
         row->step[i] = row->newStep[i] = LOUD_NONE;
      }
      row->y = y;
      row->used = ++uses;
   }
   return loudRows[oldest];
}

/**
 * Gives the loudness along a region, as far as Logic has drawn it before.
 *
 * @param ctx CGContextRef - the drawing context
 * @param box CGRect - the box of the region
 * @return const Swell * - the loudness, valid until the next call, or NULL if nothing is known
 */
static const Swell *swellOf(CGContextRef ctx, CGRect box) {
   static float raw[LOUD_SLOTS], levels[LOUD_SLOTS];
   static Swell swell;
   LoudRow *row = useSwell ? loudRowAt((int)lround(box.origin.y), NO) : NULL;
   CGRect seen = CGContextGetClipBoundingBox(ctx);
   int from, to, known = 0;

   if (!row || CGRectIsEmpty(seen)) {
      return NULL;
   }
   // The smoothing reaches past the visible part. The same steps must come out in each redraw.
   from = (int)floor(fmax(CGRectGetMinX(box), CGRectGetMinX(seen) - 260) / LOUD_STEP);
   to = (int)ceil(fmin(CGRectGetMaxX(box), CGRectGetMaxX(seen) + 260) / LOUD_STEP);
   to = to - from >= LOUD_SLOTS ? from + LOUD_SLOTS - 1 : to;
   for (int step = from; step <= to; step++) {
      int slot = loudSlot(step);

      raw[step - from] = row->step[slot] == step ? row->height[slot] : -1;
      known += row->step[slot] == step;
   }
   if (!known) {
      return NULL;
   }
   swellLevels(raw, to - from + 1, row->isNotes, fmax(LOUD_PEAK_MIN, row->peak), levels);
   swell = (Swell){ levels, from * LOUD_STEP, LOUD_STEP, to - from + 1 };
   return &swell;
}

static void redrawLoudRow(const LoudRow *row) {
   NSView *view = loudView;
   CGRect seen = view ? view.visibleRect : CGRectZero;

   [view setNeedsDisplayInRect:CGRectMake(seen.origin.x, row->box.origin.y, seen.size.width, row->box.size.height)];
}

// Keeps what the last drawing pass showed, and draws a row again if its loudness changed.
static void settleLoudness(void) {
   NSView *view = loudView;
   CFTimeInterval now = CACurrentMediaTime();

   isLoudPending = NO;
   for (int i = 0; i < LOUD_ROWS; i++) {
      LoudRow *row = loudRows[i];
      double peak = 0, change;
      int changed = 0, fresh = 0;

      if (!row || !row->isTouched) {
         continue;
      }
      row->isTouched = NO;
      change = fmax(LOUD_CHANGE, row->peak * LOUD_CHANGE_SHARE);
      for (int k = 0; k < LOUD_SLOTS; k++) {
         if (row->newStep[k] == LOUD_NONE) {
            continue;
         }
         if (row->step[k] != row->newStep[k]) {
            fresh += 1;
         } else if (fabs(row->height[k] - row->newHeight[k]) > change) {
            changed += 1;
         }
      }
      for (int k = 0; k < LOUD_SLOTS; k++) {
         // Small differences come from the way that Logic groups the columns. They are left alone.
         if (row->newStep[k] != LOUD_NONE && (changed > 3 || row->step[k] != row->newStep[k])) {
            row->step[k] = row->newStep[k];
            row->height[k] = row->newHeight[k];
         }
         row->newStep[k] = LOUD_NONE;
         peak = row->step[k] == LOUD_NONE ? peak : fmax(peak, row->height[k]);
      }
      if (peak > row->peak * 1.1 || peak < row->peak * 0.6) {
         row->peak = peak;
         changed += 4;
      }
      if (now - row->redrawStart > LOUD_REST) {
         row->redrawStart = now;
         row->redraws = 0;
      }
      if ((changed <= 3 && !fresh) || !view) {
         continue;
      }
      if (row->redraws < LOUD_REDRAWS) {
         row->redraws += 1;
         redrawLoudRow(row);
      } else if (!row->isLate) {
         // Fast scrolling uses up the redraws. One more comes after it, so that no stroke stays half done.
         row->isLate = YES;
         dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            row->isLate = NO;
            redrawLoudRow(row);
         });
      }
   }
}

/**
 * Notes the heights of a wave or of velocity bars that Logic draws in the last region.
 *
 * @param ctx CGContextRef - the drawing context
 * @param rects const CGRect * - the columns
 * @param count size_t - the number of columns
 * @param isNotes BOOL - YES for velocity bars
 */
static void noteLoudness(CGContextRef ctx, const CGRect *rects, size_t count, BOOL isNotes) {
   CGRect seen = CGRectIntersection(CGContextGetClipBoundingBox(ctx), regionBox);
   LoudRow *row;
   int from, to, unknown = 0;

   if (!useSwell || !NSThread.isMainThread || !NSView.focusView || CGRectIsEmpty(seen)) {
      return;
   }
   row = loudRowAt((int)lround(regionBox.origin.y), YES);
   if (!row) {
      return;
   }
   // Each column in this part comes with this pass, so a step without one is silent.
   from = (int)ceil(CGRectGetMinX(seen) / LOUD_STEP) + 1;
   to = (int)floor(CGRectGetMaxX(seen) / LOUD_STEP) - 1;
   to = to - from >= LOUD_SLOTS ? from + LOUD_SLOTS - 1 : to;
   for (int step = from; step <= to; step++) {
      unknown += row->step[loudSlot(step)] != step;
   }
   if (to < from || (!unknown && seen.size.width < LOUD_STRIP)) {
      return;
   }
   for (int step = from; step <= to; step++) {
      int slot = loudSlot(step);

      if (row->newStep[slot] != step) {
         row->newStep[slot] = step;
         row->newHeight[slot] = 0;
      }
   }
   for (size_t i = 0; i < count; i++) {
      CGRect column = CGRectStandardize(rects[i]);
      int first = (int)floor(CGRectGetMinX(column) / LOUD_STEP), last = (int)floor((CGRectGetMaxX(column) - 0.01) / LOUD_STEP);

      for (int step = first < from ? from : first; step <= last && step <= to; step++) {
         int slot = loudSlot(step);

         row->newHeight[slot] = (float)fmax(row->newHeight[slot], column.size.height);
      }
   }
   row->isNotes = isNotes;
   row->isTouched = YES;
   row->box = regionBox;
   loudView = NSView.focusView;
   if (!isLoudPending) {
      isLoudPending = YES;
      dispatch_async(dispatch_get_main_queue(), ^{
         settleLoudness();
      });
   }
}

// Plants are drawn once for each height step and kept, because a full redraw needs hundreds.
#define PLANT_STEP 3
#define PLANT_STEPS 48
#define PLANT_HALF 32
#define PLANT_ROOM 8
#define PLANT_FOOT 2
#define PLANT_PIXELS 2

/**
 * Paints one plant from the kept pictures.
 *
 * @param ctx CGContextRef - the drawing context
 * @param kind int - the kind of plant
 * @param x double - the place of its foot
 * @param ground double - the y of its foot
 * @param tall double - its height in points
 * @param variant uint32_t - which of the PLANT_VARIANTS
 * @param up int - 1 if larger y is higher on the screen, else -1
 */
static void paintPlant(CGContextRef ctx, int kind, double x, double ground, double tall, uint32_t variant, int up) {
   static CGImageRef kept[PLANT_KINDS][PLANT_VARIANTS][PLANT_STEPS + 1];
   int step = (int)fmin(PLANT_STEPS, fmax(1, ceil(tall / PLANT_STEP)));
   double size = step * PLANT_STEP, scale = tall / size;
   CGImageRef *plant = &kept[kind][variant % PLANT_VARIANTS][step];

   if (!*plant) {
      CGContextRef page = CGBitmapContextCreate(NULL, PLANT_HALF * 2 * PLANT_PIXELS, (size_t)(size + PLANT_ROOM) * PLANT_PIXELS, 8, 0, srgbSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);

      if (!page) {
         return;
      }
      CGContextScaleCTM(page, PLANT_PIXELS, PLANT_PIXELS);
      CGContextTranslateCTM(page, PLANT_HALF, PLANT_FOOT);
      if (paintLook == LOOK_CORDEL) {
         carveFigure(page, kind, size, variant);
      } else {
         growPlant(page, kind, size, variant);
      }
      *plant = CGBitmapContextCreateImage(page);
      CGContextRelease(page);
   }
   CGContextSaveGState(ctx);
   CGContextTranslateCTM(ctx, x, ground);
   CGContextScaleCTM(ctx, scale, up * scale);
   CGContextDrawImage(ctx, CGRectMake(-PLANT_HALF, -PLANT_FOOT, PLANT_HALF * 2, size + PLANT_ROOM), *plant);
   CGContextRestoreGState(ctx);
}

// Whether larger y is higher on the screen (1) or lower (-1).
static int upOf(CGContextRef ctx) {
   return CGContextGetCTM(ctx).d < 0 ? -1 : 1;
}

/**
 * Paints a region as a row of plants, or of woodcut figures, on a soft wash of its color.
 *
 * @param ctx CGContextRef - the drawing context
 * @param box CGRect - the box of the region, which the paint never leaves
 * @param rgb const double * - the color of the region
 * @param pigment const double * - the pigment of that color
 * @param swell const Swell * - the loudness along the region, or NULL
 */
static void paintMeadow(CGContextRef ctx, CGRect box, const double *rgb, const double *pigment, const Swell *swell) {
   CGRect seen = CGContextGetClipBoundingBox(ctx);
   int up = upOf(ctx);
   double ground = up > 0 ? CGRectGetMinY(box) + 1.5 : CGRectGetMaxY(box) - 1.5;
   BOOL isWood = paintLook == LOOK_CORDEL;
   // Woodcuts are black, so a stronger wash carries the color of the track.
   CGFloat stops[8] = { pigment[0], pigment[1], pigment[2], (isWood ? 0.55 : 0.34) * paintStrength, pigment[0], pigment[1], pigment[2], (isWood ? 0.36 : 0.05) * paintStrength };
   CGGradientRef wash = CGGradientCreateWithColorComponents(srgbSpace, stops, NULL, 2);

   CGContextSaveGState(ctx);
   CGContextSetAlpha(ctx, 1);
   CGContextSetBlendMode(ctx, kCGBlendModeNormal);
   CGContextSetLineDash(ctx, 0, NULL, 0);
   CGContextClipToRect(ctx, box);
   CGContextDrawLinearGradient(ctx, wash, CGPointMake(0, ground), CGPointMake(0, ground + up * box.size.height), 0);
   CGGradientRelease(wash);
   if (!CGRectIsEmpty(CGRectIntersection(box, seen))) {
      plantRow(ctx, CGRectGetMinX(box), CGRectGetMaxX(box), ground, box.size.height, up, CGRectGetMinX(seen), CGRectGetMaxX(seen), plantFor(rgb), (int)lround(CGRectGetMinY(box)), swell, isWood, paintPlant);
   }
   CGContextRestoreGState(ctx);
   CGPathRelease(lastShape);
   lastShape = CGPathCreateMutable();
   CGPathAddRect((CGMutablePathRef)lastShape, NULL, box);
}

/**
 * Draws a region path as a dab. Logic can fill and outline a region in one call or in two. A
 * fill becomes a dab, and the outline of that dab is then not drawn. If only the outline comes
 * through here, the flat fill is already on the page, so the dab covers it.
 *
 * @param ctx CGContextRef - the drawing context, whose current path is the region
 * @param mode CGPathDrawingMode - the drawing mode that Logic asked for
 * @param fill const CGFloat * - the fill color, with alpha
 * @return BOOL - YES if the call is done, or NO if Logic's own drawing must run
 */
static BOOL drawAsDab(CGContextRef ctx, CGPathDrawingMode mode, const CGFloat *fill) {
   static CGRect painted[DAB_MEMORY];
   static int next = 0;
   BOOL isFill = mode == kCGPathFill || mode == kCGPathEOFill, isStroke = mode == kCGPathStroke;
   CGPathRef path = CGContextCopyPath(ctx);
   CGRect box = path ? CGPathGetBoundingBox(path) : CGRectNull;
   BOOL isShape = path && isRegionShape(path, box), isKnown = NO;

   if (path) {
      traceDraw(isShape ? "region" : "region-part", box.size, fill);
   }
   if (!isShape || (isFill && fill[3] < REGION_FILL_ALPHA_MIN)) {
      CGPathRelease(path);
      return NO;
   }
   for (int i = 0; isStroke && i < DAB_MEMORY; i++) {
      isKnown = isKnown || (fabs(painted[i].origin.x - box.origin.x) < DAB_MATCH && fabs(painted[i].origin.y - box.origin.y) < DAB_MATCH
         && fabs(painted[i].size.width - box.size.width) < DAB_MATCH && fabs(painted[i].size.height - box.size.height) < DAB_MATCH);
   }
   if (!isKnown) {
      double rgb[3] = { fill[0], fill[1], fill[2] };

      toPigment(rgb, regionPigment);
      if (paintLook != LOOK_WATERCOLOR) {
         if (isStroke) {
            // Logic has filled the region already, so paper goes over that first.
            CGContextSaveGState(ctx);
            CGContextSetRGBFillColor(ctx, TRACK_PAPER[0], TRACK_PAPER[1], TRACK_PAPER[2], 1);
            CGContextBeginPath(ctx);
            CGContextAddPath(ctx, path);
            CGContextFillPath(ctx);
            CGContextRestoreGState(ctx);
         }
         paintMeadow(ctx, box, rgb, regionPigment, swellOf(ctx, box));
      } else if (isStroke) {
         paintDab(ctx, box, regionPigment, paintStrength * (isContentDark ? 1.15 : 2.3), tearOf(box), REGION_ROUND, fmin(STREAK_REACH, box.size.width * STREAK_WIDTH), path);
      } else {
         CGRect view = NSView.focusView ? NSView.focusView.visibleRect : CGRectZero;
         BOOL isCutLeft = view.size.width > 0 && box.origin.x <= CGRectGetMinX(view) - VIEW_MARGIN + 2;
         BOOL isCutRight = view.size.width > 0 && CGRectGetMaxX(box) >= CGRectGetMaxX(view) + VIEW_MARGIN - 2;

         traceDraw(isCutLeft ? isCutRight ? "cut-both" : "cut-left" : isCutRight ? "cut-right" : "whole", view.size, (CGFloat[]){ box.origin.x, CGRectGetMaxX(box), view.origin.x, CGRectGetMaxX(view) });
         paintStroke(ctx, box, regionPigment, paintStrength * (isContentDark ? 1.25 : 2.3), 1, !isCutLeft, !isCutRight, swellOf(ctx, box));
      }
      if (!isStroke) {
         painted[next] = box;
         next = (next + 1) % DAB_MEMORY;
      }
   }
   if (!isKnown) {
      CGPathRelease(regionShape);
      regionShape = CGPathRetain(lastShape);
   }
   regionContext = ctx;
   regionTime = CACurrentMediaTime();
   regionBox = box;
   // CGContextDrawPath ends the current path, so this must too.
   CGContextBeginPath(ctx);
   CGPathRelease(path);
   return YES;
}

/**
 * Recolors one premultiplied pixel of a track header knob to match the Mixer knob. The ring
 * is black, the cap is gray and the pointer is white.
 *
 * @param px uint8_t * - the RGBA pixel
 */
static void recolorKnobPixel(uint8_t *px) {
   uint8_t alpha = px[3];
   BOOL isWhite = px[0] * 10 >= alpha * 9;
   BOOL isBlack = px[0] * 10 < alpha;

   for (int c = 0; c < 3; c++) {
      if (isWhite) {
         px[c] = 0;
      } else if (isBlack) {
         px[c] = (uint8_t)(px[c] * WELL_FADE);
      } else {
         px[c] = (uint8_t)(px[c] + (alpha * surfaceMax - px[c]) * SLOT_LIGHTEN);
      }
   }
   if (isBlack) {
      px[3] = (uint8_t)(alpha * WELL_FADE);
   }
}

/**
 * Makes the ensō version of a pan knob. The white pointer of the knob gives the angle of the dot.
 *
 * @param px const uint8_t * - the RGBA pixels of the knob, top row first
 * @param width size_t - the width in pixels
 * @param height size_t - the height in pixels
 * @param row size_t - the bytes in a row
 * @return CGImageRef - a retained image
 */
static CGImageRef copyEnso(const uint8_t *px, size_t width, size_t height, size_t row) {
   double sumX = 0, sumY = 0, white = 0;
   size_t filled = 0;

   for (size_t y = 0; y < height; y++) {
      for (size_t x = 0; x < width; x++) {
         const uint8_t *p = px + y * row + x * 4;

         filled += p[3] > 40;
         if (p[3] > 120 && p[0] * 10 >= p[3] * 8) {
            sumX += (x + 0.5 - width / 2.0) * p[3];
            sumY += (y + 0.5 - height / 2.0) * p[3];
            white += p[3];
         }
      }
   }
   trace("knob %zux%zu filled=%zu white=%.0f at %.1f,%.1f", width, height, filled, white / 255, white > 0 ? sumX / white : 0, white > 0 ? sumY / white : 0);
   {
      uint8_t *ring = createEnso((int)width, (int)height, filled * 3 > width * height, white > 0, atan2(sumY, sumX));

      // In the meadow the ring is a stem and the dot is the yellow heart of a flower.
      for (size_t i = 0; ring && paintLook == LOOK_MEADOW && i < width * height; i++) {
         uint8_t *p = ring + i * 4;
         BOOL isDot = p[0] > p[1] * 1.5;

         p[0] = (uint8_t)(p[3] * (isDot ? 0.90 : 0.40));
         p[1] = (uint8_t)(p[3] * (isDot ? 0.64 : 0.55));
         p[2] = (uint8_t)(p[3] * (isDot ? 0.16 : 0.39));
      }
      return createPaintImage(ring, width, height);
   }
}

/**
 * Copies a CGImage with translucent white pixels changed to black at the same opacity. The
 * slot style also mixes other pixels toward white, the well style fades them, the knob style
 * recolors the parts of a track header knob, and the thumb style makes white pixels solid.
 *
 * @param image CGImageRef - the source image
 * @param style ImageStyle - the extra change to make
 * @return CGImageRef - a retained image, or NULL if no pixel changed
 */
static CGImageRef copyRecoloredImage(CGImageRef image, ImageStyle style) {
   size_t width = CGImageGetWidth(image), height = CGImageGetHeight(image), count = 0;
   CGContextRef ctx = CGBitmapContextCreate(NULL, width, height, 8, width * 4, srgbSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
   CGImageRef result = NULL;
   uint8_t *px;

   if (!ctx) {
      return NULL;
   }
   CGContextDrawImage(ctx, CGRectMake(0, 0, width, height), image);
   px = CGBitmapContextGetData(ctx);
   if (style == STYLE_KNOB && paintStrength > 0) {
      result = copyEnso(px, width, height, CGBitmapContextGetBytesPerRow(ctx));
      CGContextRelease(ctx);
      return result;
   }
   for (size_t i = 0; i < CGBitmapContextGetBytesPerRow(ctx) * height; i += 4) {
      uint8_t alpha = px[i + 3];

      // Premultiplied white has each channel close to alpha.
      if (style == STYLE_WHITE && alpha > 0) {
         px[i] = alpha;
         px[i + 1] = alpha;
         px[i + 2] = alpha;
         count += 1;
      } else if (style == STYLE_KNOB && alpha > 0) {
         recolorKnobPixel(px + i);
         count += 1;
      } else if (style == STYLE_THUMB) {
         if (px[i] * 10 >= alpha * 9) {
            for (int c = 0; c < 4; c++) {
               px[i + c] = (uint8_t)fmin(UINT8_MAX, px[i + c] * THUMB_GAIN);
            }
            count += 1;
         }
      } else if (alpha > 0 && alpha < OVERLAY_ALPHA_MAX && px[i] * 10 >= alpha * 9 && px[i + 1] * 10 >= alpha * 9 && px[i + 2] * 10 >= alpha * 9) {
         px[i] = 0;
         px[i + 1] = 0;
         px[i + 2] = 0;
         count += 1;
      } else if (style == STYLE_SLOT && alpha > 0) {
         for (int c = 0; c < 3; c++) {
            px[i + c] = (uint8_t)(px[i + c] + (alpha * surfaceMax - px[i + c]) * SLOT_LIGHTEN);
         }
         count += 1;
      } else if (style == STYLE_WELL && alpha > 0) {
         for (int c = 0; c < 4; c++) {
            px[i + c] = (uint8_t)(px[i + c] * WELL_FADE);
         }
         count += 1;
      }
   }
   if (count > 0) {
      result = CGBitmapContextCreateImage(ctx);
   }
   CGContextRelease(ctx);
   return result;
}

/**
 * Separates a track icon into its colored tile and its pale glyph. The tile becomes a dab, and
 * the glyph becomes ink.
 *
 * @param ctx CGContextRef - a bitmap with the icon, which this function releases
 * @param style ImageStyle * - becomes STYLE_PLAIN if the image has no colored tile
 * @param dab NSArray<NSNumber *> ** - gets the color of the tile
 * @return CGImageRef - a retained image of the glyph, or NULL
 */
static CGImageRef copyIconGlyph(CGContextRef ctx, ImageStyle *style, NSArray<NSNumber *> **dab) {
   size_t width = CGBitmapContextGetWidth(ctx), height = CGBitmapContextGetHeight(ctx), row = CGBitmapContextGetBytesPerRow(ctx), colored = 0;
   uint8_t *px = CGBitmapContextGetData(ctx);
   double sum[4] = { 0, 0, 0, 0 };
   CGImageRef result = NULL;

   for (size_t y = 0; y < height; y++) {
      for (size_t x = 0; x < width; x++) {
         uint8_t *p = px + y * row + x * 4;
         int high = p[0] > p[1] ? p[0] : p[1], low = p[0] < p[1] ? p[0] : p[1];
         double vivid;

         high = p[2] > high ? p[2] : high;
         low = p[2] < low ? p[2] : low;
         if (!p[3]) {
            continue;
         }
         vivid = (double)(high - low) / p[3];
         if (vivid > ICON_SPREAD_MIN) {
            colored += 1;
            for (int c = 0; c < 4; c++) {
               sum[c] += p[c];
            }
         }
         putPixel(p, INK, p[3] / 255.0 * (1 - smoothRange(0.08, ICON_SPREAD_MIN, vivid)) * 0.8);
      }
   }
   if ((double)colored < ICON_COLORED_MIN * (double)(width * height)) {
      *style = STYLE_PLAIN;
   } else {
      *dab = @[ @(sum[0] / sum[3]), @(sum[1] / sum[3]), @(sum[2] / sum[3]) ];
      result = CGBitmapContextCreateImage(ctx);
   }
   CGContextRelease(ctx);
   return result;
}

/**
 * Makes the painted version of a piece of a track header control. A gray button piece becomes
 * clear. A colored piece keeps its color for the dab that hookRepDraw paints, and its pixels
 * are a plain wash, so that an active button always shows.
 *
 * @param image CGImageRef - the source image
 * @param style ImageStyle * - STYLE_BUTTON, STYLE_STROKE or STYLE_DROP. A glyph is not a piece
 *    of a button, so its style becomes STYLE_PLAIN.
 * @param dab NSArray<NSNumber *> ** - gets the color of an active button
 * @return CGImageRef - a retained image, or NULL
 */
static CGImageRef copyPaintedPiece(CGImageRef image, ImageStyle *style, NSArray<NSNumber *> **dab) {
   size_t width = CGImageGetWidth(image), height = CGImageGetHeight(image), filled = 0;
   double sum[4] = { 0, 0, 0, 0 };
   BOOL isColored;
   CGContextRef ctx;
   CGImageRef result;
   uint8_t *px;
   size_t row;

   if (*style == STYLE_DROP) {
      return createPaintImage(createDrop((int)width, (int)height, SLIDER_PIGMENT), width, height);
   }
   ctx = CGBitmapContextCreate(NULL, width, height, 8, width * 4, srgbSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
   if (!ctx) {
      return NULL;
   }
   CGContextDrawImage(ctx, CGRectMake(0, 0, width, height), image);
   px = CGBitmapContextGetData(ctx);
   row = CGBitmapContextGetBytesPerRow(ctx);
   for (size_t y = 0; y < height; y++) {
      for (size_t x = 0; x < width; x++) {
         uint8_t *p = px + y * row + x * 4;

         filled += p[3] > 0;
         for (int c = 0; c < 4; c++) {
            sum[c] += p[c];
         }
      }
   }
   if (*style == STYLE_ICON) {
      return copyIconGlyph(ctx, style, dab);
   }
   if (*style == STYLE_BUTTON && (double)filled < BUTTON_COVERAGE_MIN * (double)(width * height)) {
      *style = STYLE_PLAIN;
      CGContextRelease(ctx);
      return NULL;
   }
   isColored = fmax(sum[0], fmax(sum[1], sum[2])) - fmin(sum[0], fmin(sum[1], sum[2])) > sum[3] * BEVEL_SPREAD_MIN;
   if (*style == STYLE_BUTTON && isColored) {
      // The round corners of an end piece tell which end it is: 1 for the left, -1 for the right.
      int left = 0, right = 0;

      for (size_t y = 0; y < height; y++) {
         left += px[y * row + 3];
         right += px[y * row + (width - 1) * 4 + 3];
      }
      *dab = @[ @(sum[0] / sum[3]), @(sum[1] / sum[3]), @(sum[2] / sum[3]), @(left < right ? 1 : left > right ? -1 : 0) ];
   }
   for (size_t y = 0; y < height; y++) {
      double far = fabs((y + 0.5) / height - 0.5), line = 1 - smoothRange(STROKE_HALF - 0.05, STROKE_HALF + 0.03, far);

      for (size_t x = 0; x < width; x++) {
         uint8_t *p = px + y * row + x * 4;

         if (*style == STYLE_STROKE) {
            // The original opacity keeps the ends of the slider round.
            putPixel(p, SLIDER_LINE, p[3] > 0 ? line * 0.75 : 0);
         } else if (!isColored) {
            memset(p, 0, 4);
         } else {
            // A soft wash that the dab covers. It shows by itself if no dab comes.
            double rgb[3] = { sum[0] / sum[3], sum[1] / sum[3], sum[2] / sum[3] }, pigment[3];

            toPigment(rgb, pigment);
            putPixel(p, pigment, p[3] / 255.0 * 0.12 * (1 - smoothRange(0.24, 0.42, far)));
         }
      }
   }
   result = CGBitmapContextCreateImage(ctx);
   CGContextRelease(ctx);
   return result;
}

static NSBitmapImageRep *recoloredRep(NSImageRep *rep, ImageStyle style) {
   // A vector rep has no pixels of its own.
   NSRect bounds = rep.pixelsWide > 0 ? NSMakeRect(0, 0, rep.pixelsWide, rep.pixelsHigh) : NSMakeRect(0, 0, rep.size.width * 2, rep.size.height * 2);
   CGImageRef source = [rep CGImageForProposedRect:&bounds context:nil hints:nil];
   CGImageRef changed = NULL;
   NSBitmapImageRep *replacement;
   NSArray<NSNumber *> *dab = nil;

   if (source && style >= STYLE_BUTTON) {
      changed = copyPaintedPiece(source, &style, &dab);
      trace("piece style=%d size=%.0fx%.0f colored=%d", (int)style, rep.size.width, rep.size.height, dab != nil);
   }
   if (source && !changed && style < STYLE_BUTTON) {
      changed = copyRecoloredImage(source, style);
   }

   if (!changed) {
      return nil;
   }
   replacement = [[NSBitmapImageRep alloc] initWithCGImage:changed];
   replacement.size = rep.size;
   // The rep hook must not change a replacement a second time.
   objc_setAssociatedObject(replacement, &mappedKey, [NSNull null], OBJC_ASSOCIATION_RETAIN);
   if (style == STYLE_BUTTON) {
      objc_setAssociatedObject(replacement, &bevelKey, @NO, OBJC_ASSOCIATION_RETAIN);
      objc_setAssociatedObject(replacement, &dabKey, dab, OBJC_ASSOCIATION_RETAIN);
   } else if (style == STYLE_ICON) {
      objc_setAssociatedObject(replacement, &iconKey, dab, OBJC_ASSOCIATION_RETAIN);
   } else if (style == STYLE_STROKE || style == STYLE_DROP) {
      objc_setAssociatedObject(replacement, style == STYLE_DROP ? &dropKey : &strokeKey, @YES, OBJC_ASSOCIATION_RETAIN);
   }
   CGImageRelease(changed);
   recoloredImages += 1;
   return replacement;
}

static NSImage *recoloredImage(NSImage *image, ImageStyle style) {
   NSImage *copy = nil;

   if (![image isKindOfClass:[NSImage class]] || image.isTemplate) {
      return image;
   }
   for (NSImageRep *rep in image.representations) {
      NSBitmapImageRep *replacement = recoloredRep(rep, style);

      if (!replacement) {
         continue;
      }
      if (!copy) {
         copy = [image copy];
         for (NSImageRep *old in copy.representations) {
            [copy removeRepresentation:old];
         }
      }
      [copy addRepresentation:replacement];
   }
   return copy ?: image;
}

/**
 * Applies recoloredImage to an asset. Asset builders return one image per button state in
 * nested dictionaries.
 *
 * @param asset id - an NSImage or a dictionary of assets
 * @param style ImageStyle - the extra change to make
 * @return id - the asset with images replaced
 */
static id recoloredAsset(id asset, ImageStyle style) {
   if ([asset isKindOfClass:[NSDictionary class]]) {
      NSMutableDictionary *copy = [asset mutableCopy];

      for (id key in [asset allKeys]) {
         copy[key] = recoloredAsset(asset[key], style);
      }
      return copy;
   }
   return recoloredImage(asset, style);
}

// Slot labels are dark in this theme, so the blue and green slots must be light.
static ImageStyle assetStyle(id description) {
   NSString *text = [NSString stringWithFormat:@"%@", description];

   if ([text containsString:@"mixer_insert_empty"] || [text containsString:@"mixer_insert_audio_empty"]) {
      return STYLE_WELL;
   }
   if ([text containsString:@"mixer_insert_audio"] || [text containsString:@"mixer_insert_midi"]) {
      return STYLE_SLOT;
   }
   if ([text containsString:@"mixer_send"] && ![text containsString:@"mixer_sendvolume"]) {
      return STYLE_SLOT;
   }
   for (NSString *well in @[ @"mixer_display", @"mixer_eq", @"mixer_levelmeter_bg", @"mixer_panner_stereo_bg" ]) {
      if ([text containsString:well]) {
         return STYLE_WELL;
      }
   }
   return STYLE_PLAIN;
}

/**
 * Returns the code range of a Logic function. The two symbols must be adjacent in Logic.
 *
 * @param first const char * - the symbol of the function
 * @param next const char * - the symbol after the function
 * @return ImageRange - the range, or an empty range if a symbol is missing
 */
static ImageRange functionRange(const char *first, const char *next) {
   uintptr_t start = (uintptr_t)dlsym(RTLD_DEFAULT, first), end = (uintptr_t)dlsym(RTLD_DEFAULT, next);

   return start && end ? (ImageRange){ start, end } : (ImageRange){ 0, 0 };
}

/**
 * Returns whether the call stack passes through one of two functions. This compares addresses,
 * because a symbol lookup with dladdr scans the Logic symbol table and takes about 30 ms.
 *
 * @param first ImageRange - a function
 * @param second ImageRange - a function, or an empty range
 * @return BOOL - YES if a frame is inside a function
 */
static BOOL isCalledFrom(ImageRange first, ImageRange second) {
   void *frames[MAX_STACK_FRAMES];
   int depth = backtrace(frames, MAX_STACK_FRAMES);

   for (int i = 0; i < depth; i++) {
      uintptr_t pc = (uintptr_t)frames[i] & ADDRESS_MASK;

      if ((pc >= first.start && pc < first.end) || (pc >= second.start && pc < second.end)) {
         return YES;
      }
   }
   return NO;
}

// Track header images have no name, so the size and the caller identify them. This runs once
// per image. The volume slider is the only 20 point high image in the track header.
static ImageStyle drawStyle(NSSize size) {
   BOOL isKnobSize = size.width == KNOB_IMAGE_SIZE && size.height == KNOB_IMAGE_SIZE;

   if (isKnobSize && isCalledFrom(panKnobDraw, arrangeKnobDraw)) {
      return STYLE_KNOB;
   }
   if (size.height == VOLUME_IMAGE_HEIGHT && isCalledFrom(trackHeaderDraw, (ImageRange){ 0, 0 })) {
      if (paintStrength > 0) {
         return size.width == VOLUME_IMAGE_HEIGHT ? STYLE_DROP : STYLE_STROKE;
      }
      return size.width == VOLUME_IMAGE_HEIGHT ? STYLE_THUMB : STYLE_WELL;
   }
   if (paintStrength > 0 && size.height == BUTTON_IMAGE_HEIGHT && isCalledFrom(trackHeaderDraw, (ImageRange){ 0, 0 })) {
      return STYLE_BUTTON;
   }
   if (paintStrength > 0 && fmin(size.width, size.height) >= ICON_MIN && isCalledFrom(trackHeaderDraw, (ImageRange){ 0, 0 })) {
      return STYLE_ICON;
   }
   return STYLE_PLAIN;
}

/**
 * Returns the recolored copy of a small image, made once per image. The track header draws
 * buttons from a C++ asset cache, so its images never pass through the asset builders.
 *
 * @param image NSImage * - the image that Logic is about to draw
 * @return NSImage * - the image to draw
 */
static NSImage *drawableImage(NSImage *image) {
   id tag;

   if (!image || image.size.width > DRAW_IMAGE_MAX || image.size.height > DRAW_IMAGE_MAX) {
      return image;
   }
   tag = objc_getAssociatedObject(image, &mappedKey);
   if (!tag) {
      tag = recoloredImage(image, drawStyle(image.size));
      objc_setAssociatedObject(image, &mappedKey, tag == image ? [NSNull null] : tag, OBJC_ASSOCIATION_RETAIN);
      return tag;
   }
   return tag == [NSNull null] ? image : tag;
}

typedef void (*ImageDraw)(id, SEL, NSRect, NSRect, NSCompositingOperation, CGFloat, BOOL, NSDictionary *);
typedef BOOL (*RepDraw)(id, SEL, NSRect, NSRect, NSCompositingOperation, CGFloat, BOOL, NSDictionary *);

static CGRect deviceRect(NSRect rect) {
   CGContextRef ctx = NSGraphicsContext.currentContext.CGContext;

   return ctx ? CGContextConvertRectToDeviceSpace(ctx, rect) : rect;
}

/**
 * Returns whether a rep is a piece of a button with a colored fill, measured once per rep.
 * Drawing the rep into one pixel gives its average color.
 *
 * @param rep NSImageRep * - the rep
 * @return BOOL - YES if the rep is a colored bevel
 */
static BOOL isColoredBevel(NSImageRep *rep) {
   NSNumber *known = objc_getAssociatedObject(rep, &bevelKey);
   NSRect bounds = NSMakeRect(0, 0, rep.pixelsWide, rep.pixelsHigh);
   CGImageRef image;
   CGContextRef ctx;
   uint8_t *px;
   BOOL isColored;

   if (known || rep.size.height != BUTTON_IMAGE_HEIGHT) {
      return known.boolValue;
   }
   image = [rep CGImageForProposedRect:&bounds context:nil hints:nil];
   ctx = image ? CGBitmapContextCreate(NULL, 1, 1, 8, 4, srgbSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast) : NULL;
   if (!ctx) {
      return NO;
   }
   CGContextDrawImage(ctx, CGRectMake(0, 0, 1, 1), image);
   px = CGBitmapContextGetData(ctx);
   isColored = fmax(px[0], fmax(px[1], px[2])) - fmin(px[0], fmin(px[1], px[2])) > px[3] * BEVEL_SPREAD_MIN;
   CGContextRelease(ctx);
   objc_setAssociatedObject(rep, &bevelKey, @(isColored), OBJC_ASSOCIATION_RETAIN);
   return isColored;
}

/**
 * Returns whether a draw lands inside the current colored button, and ends the button if not.
 *
 * @param rect NSRect - the destination
 * @return BOOL - YES if the center of the destination is inside the button
 */
static BOOL isOverBevel(NSRect rect) {
   CGRect device = deviceRect(rect);
   BOOL isOver = CGRectContainsPoint(coloredBevel, CGPointMake(CGRectGetMidX(device), CGRectGetMidY(device)));

   isOnBevel = NO;
   if (!isOver) {
      coloredBevel = CGRectNull;
   }
   return isOver;
}

/**
 * Records a piece of a button. A segment separator is a gray piece, and it can come between the
 * fill and the glyph, so it keeps the button rectangle.
 *
 * @param rep NSImageRep * - the rep that the caller is about to draw
 * @param rect NSRect - the destination
 * @return BOOL - YES if the rep is a button piece
 */
static BOOL noteBevel(NSImageRep *rep, NSRect rect) {
   if (rep.size.height != BUTTON_IMAGE_HEIGHT) {
      return NO;
   }
   if (isColoredBevel(rep)) {
      CGRect device = deviceRect(rect);
      BOOL isSameButton = isOnBevel && fabs(CGRectGetMinY(coloredBevel) - CGRectGetMinY(device)) < 1;

      coloredBevel = isSameButton ? CGRectUnion(coloredBevel, device) : device;
      isOnBevel = YES;
   } else {
      isOnBevel = NO;
   }
   return YES;
}

/**
 * Returns the rep to draw. Active buttons keep their fill, so a glyph inside one must stay white.
 *
 * @param rep NSImageRep * - the rep that the caller is about to draw
 * @param shown NSImageRep * - the rep that the theme chose
 * @param rect NSRect - the destination
 * @return NSImageRep * - the rep to draw
 */
static NSImageRep *repOnBevel(NSImageRep *rep, NSImageRep *shown, NSRect rect) {
   id white;

   if (noteBevel(rep, rect) || !isOverBevel(rect)) {
      return shown;
   }
   white = objc_getAssociatedObject(rep, &whiteKey);
   if (!white) {
      white = recoloredRep(rep, STYLE_WHITE) ?: rep;
      objc_setAssociatedObject(rep, &whiteKey, white, OBJC_ASSOCIATION_RETAIN);
   }
   return white;
}

/**
 * Paints the parts of a track header control that a picture cannot hold: the dab behind an
 * active button, and the wet paint between the start of a slider and its drop.
 *
 * @param rep NSImageRep * - the rep that is about to be drawn
 * @param rect NSRect - the destination
 * @return BOOL - YES if the paint replaces the rep
 */
static BOOL paintControl(NSImageRep *rep, NSRect rect) {
   // The start of the last slider line, in device space, because the pieces come one by one.
   static CGRect line;
   NSArray<NSNumber *> *dab = objc_getAssociatedObject(rep, &dabKey);
   CGContextRef ctx = NSGraphicsContext.currentContext.CGContext;

   if (!ctx) {
      return NO;
   }
   if (dab) {
      double rgb[3] = { dab[0].doubleValue, dab[1].doubleValue, dab[2].doubleValue }, pigment[3], side = dab[3].doubleValue;
      BOOL isWide = rect.size.width >= BUTTON_CENTER_MIN;

      // The center piece often takes another way to the screen, so an end piece paints the dab.
      if (side != 0 || isWide) {
         double x = isWide ? NSMidX(rect) : side > 0 ? NSMaxX(rect) + BUTTON_CENTER_HALF : NSMinX(rect) - BUTTON_CENTER_HALF;

         if (rgb[0] > SEAL_RED_MIN * fmax(rgb[1], rgb[2])) {
            CGRect seal = CGRectMake(x - BUTTON_SEAL / 2, NSMidY(rect) - BUTTON_SEAL / 2, BUTTON_SEAL, BUTTON_SEAL);

            // Record is a red seal. The letter that follows inside it stays white.
            if (paintLook == LOOK_MEADOW) {
               CGContextSaveGState(ctx);
               drawLadybird(ctx, x, NSMidY(rect), BUTTON_SEAL / 2, upOf(ctx));
               CGContextRestoreGState(ctx);
            } else {
               paintDab(ctx, seal, SEAL_PIGMENT, 1.5, 1.6, 4, 0, NULL);
            }
            coloredBevel = deviceRect(seal);
            isOnBevel = YES;
            return YES;
         }
         toPigment(rgb, pigment);
         paintDab(ctx, CGRectMake(x - BUTTON_DAB / 2, NSMidY(rect) - BUTTON_DAB / 2, BUTTON_DAB, BUTTON_DAB), pigment, 1.35, 2.6, BUTTON_DAB, 0, NULL);
      }
      return YES;
   }
   dab = objc_getAssociatedObject(rep, &iconKey);
   if (dab) {
      double rgb[3] = { dab[0].doubleValue, dab[1].doubleValue, dab[2].doubleValue }, pigment[3];
      // A swatch of the brush in the color of the track. It takes the place of the glyph.
      CGFloat high = fmin(28, fmin(rect.size.width, rect.size.height) * 1.1), wide = high * 1.3;

      if (paintLook != LOOK_WATERCOLOR) {
         int up = upOf(ctx);

         high = fmin(38, fmin(rect.size.width, rect.size.height) * 1.3);
         paintPlant(ctx, plantFor(rgb), NSMidX(rect), NSMidY(rect) - up * high / 2, high, 1, up);
         return YES;
      }
      toPigment(rgb, pigment);
      paintStroke(ctx, CGRectMake(NSMidX(rect) - wide / 2, NSMidY(rect) - high / 2, wide, high), pigment, 1.15, SWATCH_SCALE, YES, YES, NULL);
      return YES;
   }
   if (objc_getAssociatedObject(rep, &strokeKey)) {
      CGRect device = deviceRect(rect);

      if (fabs(CGRectGetMidY(line) - CGRectGetMidY(device)) > 1 || device.origin.x < line.origin.x) {
         line = device;
      }
   } else if (objc_getAssociatedObject(rep, &dropKey)) {
      CGRect device = deviceRect(rect);
      BOOL hasLine = fabs(CGRectGetMidY(line) - CGRectGetMidY(device)) <= 1 && line.origin.x < device.origin.x;

      if (paintLook != LOOK_WATERCOLOR) {
         CGFloat start = hasLine ? CGRectGetMinX(CGContextConvertRectToUserSpace(ctx, line)) : NSMidX(rect);

         CGContextSaveGState(ctx);
         if (paintLook == LOOK_CORDEL) {
            CGContextSetLineCap(ctx, kCGLineCapRound);
            drawWoodSlider(ctx, start, NSMidX(rect), NSMidY(rect));
         } else {
            drawStemSlider(ctx, start, NSMidX(rect), NSMidY(rect), 1);
         }
         CGContextRestoreGState(ctx);
         return YES;
      }
      if (hasLine) {
         CGRect start = CGContextConvertRectToUserSpace(ctx, line);
         CGFloat x = CGRectGetMinX(start) + 1, half = rect.size.height * STROKE_HALF + 0.8;

         paintDab(ctx, CGRectMake(x, NSMidY(rect) - half, NSMidX(rect) - x, half * 2), SLIDER_PIGMENT, 0.9, 1.4, REGION_ROUND, 0, NULL);
      }
      paintDab(ctx, NSInsetRect(rect, 1.5, 1.5), SLIDER_PIGMENT, 1.05, 2, REGION_ROUND, 0, NULL);
      return YES;
   }
   return NO;
}

/**
 * Draws the recolored copy of a small image rep, made once per rep. MADrawingThreePartImage
 * draws the center of some buttons from the rep directly, so the NSImage hooks miss it.
 *
 * @param rep NSImageRep * - the rep that the caller is about to draw
 * @return BOOL - the result of the original draw method
 */
static BOOL hookRepDraw(NSImageRep *rep, SEL sel, NSRect rect, NSRect from, NSCompositingOperation op, CGFloat fraction, BOOL flipped, NSDictionary *hints) {
   NSImageRep *shown = rep;
   BOOL isSmall = rep.size.width <= DRAW_IMAGE_MAX && rep.size.height <= DRAW_IMAGE_MAX;

   if (isLogicCaller(__builtin_return_address(0)) && isSmall) {
      id tag = objc_getAssociatedObject(rep, &mappedKey);

      if (!tag) {
         tag = recoloredRep(rep, drawStyle(rep.size)) ?: [NSNull null];
         objc_setAssociatedObject(rep, &mappedKey, tag, OBJC_ASSOCIATION_RETAIN);
      }
      shown = tag == [NSNull null] ? rep : tag;
   }
   // Track icons come through NSImage, so the caller is AppKit.
   // A replacement, such as the drop of a slider, is already painted.
   if (paintStrength > 0 && shown == rep && !objc_getAssociatedObject(rep, &mappedKey) && fmin(rep.size.width, rep.size.height) >= ICON_MIN && isSmall) {
      id icon = objc_getAssociatedObject(rep, &iconTriedKey);

      if (!icon && isCalledFrom(trackHeaderDraw, (ImageRange){ 0, 0 })) {
         icon = recoloredRep(rep, STYLE_ICON) ?: [NSNull null];
         if (icon != [NSNull null] && !objc_getAssociatedObject(icon, &iconKey)) {
            icon = [NSNull null];
         }
         objc_setAssociatedObject(rep, &iconTriedKey, icon, OBJC_ASSOCIATION_RETAIN);
      }
      shown = icon && icon != [NSNull null] ? icon : shown;
   }
   // Most button pieces and glyphs reach this method through NSImage, with an AppKit caller.
   if (isSmall) {
      shown = repOnBevel(rep, shown, rect);
   }
   if (isSmall && paintStrength > 0 && paintControl(shown, rect)) {
      return YES;
   }
   return ((RepDraw)origRepDraw)(shown, sel, rect, from, op, fraction, flipped, hints);
}

static void hookImageDraw(NSImage *image, SEL sel, NSRect rect, NSRect from, NSCompositingOperation op, CGFloat fraction, BOOL flipped, NSDictionary *hints) {
   NSImage *shown = isLogicCaller(__builtin_return_address(0)) ? drawableImage(image) : image;

   ((ImageDraw)origImageDraw)(shown, sel, rect, from, op, fraction, flipped, hints);
}

/**
 * Returns the best rep of the recolored copy of an image. MADrawingThreePartImage draws the
 * center piece from this rep, for example the 1 by 20 center of the track header volume slider.
 * The rep is an NSImageRepGeometryProxy, which has its own draw method, so the rep hook misses it.
 *
 * @param image NSImage * - the image
 * @return NSImageRep * - the rep to draw
 */
static NSImageRep *hookBestRep(NSImage *image, SEL sel, NSRect rect, NSGraphicsContext *context, NSDictionary *hints) {
   uintptr_t caller = (uintptr_t)__builtin_return_address(0) & ADDRESS_MASK;
   NSImage *shown = caller >= threePartDraw.start && caller < threePartDraw.end ? drawableImage(image) : image;

   // The normal answer is a proxy, which hides the marks that paintControl looks for.
   if (paintStrength > 0 && shown != image) {
      NSImageRep *painted = nil;

      for (NSImageRep *rep in shown.representations) {
         BOOL isPainted = objc_getAssociatedObject(rep, &bevelKey) || objc_getAssociatedObject(rep, &strokeKey);

         painted = isPainted && rep.pixelsWide > painted.pixelsWide ? rep : painted;
      }
      if (painted) {
         return painted;
      }
   }
   return ((NSImageRep *(*)(id, SEL, NSRect, id, id))origBestRep)(shown, sel, rect, context, hints);
}

static void interposeThreePart(NSRect frame, NSImage *start, NSImage *center, NSImage *end, BOOL vertical, NSCompositingOperation op, CGFloat fraction, BOOL flipped) {
   if (isLogicCaller(__builtin_return_address(0))) {
      start = drawableImage(start);
      center = drawableImage(center);
      end = drawableImage(end);
   }
   NSDrawThreePartImage(frame, start, center, end, vertical, op, fraction, flipped);
}

/**
 * Draws a path. CRegionUI::colorOfOutline() returns a fixed black, so no color hook sees the
 * region outline. The region draw functions reach this call through GC::drawPath and
 * GC::_renderPath, so the third return address identifies them. The outline becomes a dark
 * shade of the region fill.
 *
 * @param ctx CGContextRef - the drawing context
 * @param mode CGPathDrawingMode - the drawing mode
 */
static void interposeDrawPath(CGContextRef ctx, CGPathDrawingMode mode) {
   uintptr_t caller = 0;
   CGColorRef fill = NULL;
   size_t count = 0;

   if (isLogicCaller(__builtin_return_address(0))) {
      caller = (uintptr_t)__builtin_return_address(2) & ADDRESS_MASK;
   }
   if (caller >= regionDrawStart && caller < regionDrawEnd && fillColorOf) {
      fill = fillColorOf(ctx);
      count = fill ? CGColorGetNumberOfComponents(fill) : 0;
   }
   if (count == 4) {
      const CGFloat *c = CGColorGetComponents(fill);
      CGFloat values[4] = { c[0] * REGION_OUTLINE_DARKEN, c[1] * REGION_OUTLINE_DARKEN, c[2] * REGION_OUTLINE_DARKEN, c[3] };
      CGFloat pigment[4] = { c[0], c[1], c[2], c[3] };
      CGColorRef outline;

      if (paintStrength > 0 && isRegionPass(ctx) && isSelectionStrip(CGContextGetPathBoundingBox(ctx))) {
         CGContextBeginPath(ctx);
         drawPencilBox(ctx, regionBox);
         return;
      }
      if (paintStrength > 0 && drawAsDab(ctx, mode, pigment)) {
         return;
      }
      outline = CGColorCreate(srgbSpace, values);
      CGContextSaveGState(ctx);
      CGContextSetStrokeColorWithColor(ctx, outline);
      CGContextDrawPath(ctx, mode);
      CGContextRestoreGState(ctx);
      CGColorRelease(outline);
      return;
   }
   if (paintStrength > 0 && isLogicCaller(__builtin_return_address(0))) {
      CGRect box = CGContextGetPathBoundingBox(ctx);
      CGColorRef color = fillColorOf ? fillColorOf(ctx) : NULL;
      const CGFloat *c = color && CGColorGetNumberOfComponents(color) == 4 ? CGColorGetComponents(color) : NULL;
      BOOL isLine = fmax(box.size.width, box.size.height) >= HAIRLINE_LENGTH && fmin(box.size.width, box.size.height) < HAIRLINE_MAX;

      traceDraw(mode == kCGPathStroke ? "path-stroke" : "path-fill", box.size, c);
      if (mode != kCGPathStroke && isPanArc(box.size)) {
         CGContextBeginPath(ctx);
         return;
      }
      // The bright frame and title strip of a selected region. The stroke after the fill is part of it.
      if (isRegionPass(ctx) && color && isLightColor(color) && isCalledBy("drawRegionFrame", 4)) {
         CGRect seen = CGContextGetClipBoundingBox(ctx);

         // Logic clips the fill to the title strip and the stroke to the rest, so each draws its part.
         traceDraw(mode == kCGPathStroke ? "frame-clip" : "strip-clip", seen.size, NULL);
         CGContextBeginPath(ctx);
         drawPencilBox(ctx, regionBox);
         return;
      }
      // The colored tile behind a track icon.
      if (c && mode != kCGPathStroke && c[3] > REGION_FILL_ALPHA_MIN && fmax(c[0], fmax(c[1], c[2])) - fmin(c[0], fmin(c[1], c[2])) > ICON_SPREAD_MIN
         && box.size.width >= 14 && box.size.width <= 60 && box.size.height >= 14 && box.size.height <= 60 && isCalledFrom(trackHeaderDraw, (ImageRange){ 0, 0 })) {
         double rgb[3] = { c[0], c[1], c[2] }, pigment[3];

         toPigment(rgb, pigment);
         CGContextBeginPath(ctx);
         paintDab(ctx, box, pigment, 1.3, 3, box.size.height, 0, NULL);
         return;
      }
      if (isLine && useLines && !(isRegionPass(ctx) && isInRegionCode())) {
         CGContextSaveGState(ctx);
         CGContextSetAlpha(ctx, HAIRLINE_ALPHA);
         CGContextDrawPath(ctx, mode);
         CGContextRestoreGState(ctx);
         return;
      }
   }
   CGContextDrawPath(ctx, mode);
}

static BOOL hasHandFont = NO;

/**
 * Returns the handwriting version of a system font.
 *
 * @param font NSFont * - any font
 * @return NSFont * - the handwriting, or the same font if it is a special one or too small
 */
static NSFont *handFont(NSFont *font) {
   BOOL isSystem = [font.fontName hasPrefix:@"."] || [font.fontName hasPrefix:@"Helvetica"] || [font.fontName hasPrefix:@"SF"] || [font.fontName hasPrefix:@"Lucida"];

   if (!hasHandFont || !isSystem || font.pointSize < HAND_SIZE_MIN || font.pointSize > HAND_SIZE_MAX) {
      return font;
   }
   return [NSFont fontWithName:HAND_FONT size:font.pointSize * HAND_SCALE] ?: font;
}

static BOOL isLightColor(CGColorRef color) {
   const CGFloat *c = CGColorGetComponents(color);
   size_t count = CGColorGetNumberOfComponents(color);

   if (count == 2) {
      return c[0] > LIGHT_MIN;
   }
   return count == 4 && 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2] > LIGHT_MIN;
}

// Whether a rectangle is the strip along one edge of the last region that marks a selection.
static BOOL isSelectionStrip(CGRect rect) {
   BOOL isWide = fabs(rect.origin.x - regionBox.origin.x) < 4 && fabs(rect.size.width - regionBox.size.width) < 6;
   BOOL isAtEdge = fabs(CGRectGetMinY(rect) - CGRectGetMinY(regionBox)) < 3 || fabs(CGRectGetMaxY(rect) - CGRectGetMaxY(regionBox)) < 3;

   return isWide && isAtEdge && rect.size.height >= 8 && rect.size.height <= fmax(24, regionBox.size.height * 0.5);
}

static void drawPencilBox(CGContextRef ctx, CGRect box) {
   CGFloat pencil[4] = { INK[0], INK[1], INK[2], 0.75 };
   CGColorRef color = CGColorCreate(srgbSpace, pencil);

   CGContextSaveGState(ctx);
   CGContextSetStrokeColorWithColor(ctx, color);
   CGContextSetLineWidth(ctx, 1.2);
   CGContextSetLineDash(ctx, 0, NULL, 0);
   CGContextStrokeRect(ctx, CGRectInset(box, 0.8, 0.8));
   CGContextRestoreGState(ctx);
   CGColorRelease(color);
}

/**
 * Sets the fill color, and keeps text white on a colored button. The factory hooks turn this
 * text black, and Logic draws it right after the button.
 *
 * @param ctx CGContextRef - the drawing context
 * @param color CGColorRef - the fill color
 */
static void interposeFillColor(CGContextRef ctx, CGColorRef color) {
   const CGFloat *c = isOnBevel && color ? CGColorGetComponents(color) : NULL;
   size_t count = c ? CGColorGetNumberOfComponents(color) : 0;

   if (count >= 2 && fmax(c[0], c[count > 2 ? count - 2 : 0]) < BLACK_MAX) {
      CGFloat values[4] = { 1, 1, 1, c[count - 1] };
      CGColorRef white = CGColorCreate(srgbSpace, values);

      CGContextSetFillColorWithColor(ctx, white);
      CGColorRelease(white);
      return;
   }
   if (paintStrength > 0 && useInk && color && isRegionPass(ctx) && isLightColor(color)) {
      if (isInRegionCode()) {
         CGColorRef ink = createRegionInk(CGColorGetAlpha(color));

         CGContextSetFillColorWithColor(ctx, ink);
         CGColorRelease(ink);
         return;
      }
   }
   CGContextSetFillColorWithColor(ctx, color);
}

// Logic sets the colors of notes with this call or with the one above.
static void interposeFillRGB(CGContextRef ctx, CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
   if (paintStrength > 0 && useInk && isRegionPass(ctx) && 0.3 * r + 0.59 * g + 0.11 * b > LIGHT_MIN && isInRegionCode()) {
      CGColorRef ink = createRegionInk(a);

      CGContextSetFillColorWithColor(ctx, ink);
      CGColorRelease(ink);
      return;
   }
   CGContextSetRGBFillColor(ctx, r, g, b, a);
}

static void interposeStrokeColor(CGContextRef ctx, CGColorRef color) {
   if (paintStrength > 0 && color && isRegionPass(ctx) && isLightColor(color) && isInRegionCode()) {
      CGColorRef ink = createRegionInk(CGColorGetAlpha(color));

      CGContextSetStrokeColorWithColor(ctx, ink);
      CGColorRelease(ink);
      return;
   }
   CGContextSetStrokeColorWithColor(ctx, color);
}

/**
 * Fills notes or waves of the last region. Light ones become ink. Dark ones, such as the
 * velocity bars, stay inside the uneven edge of the dab.
 *
 * @param ctx CGContextRef - the drawing context
 * @param rects const CGRect * - the rectangles
 * @param count size_t - the number of rectangles
 * @param fill CGColorRef - the fill color that Logic chose
 */
static void fillInRegion(CGContextRef ctx, const CGRect *rects, size_t count, CGColorRef fill, BOOL isWave) {
   BOOL isLight = useInk && isLightColor(fill);

   // The height of the plants already shows how hard the notes are played.
   if (paintLook != LOOK_WATERCOLOR && !isLight) {
      return;
   }
   CGContextSaveGState(ctx);
   if (paintLook != LOOK_WATERCOLOR) {
      CGContextSetAlpha(ctx, isWave ? MEADOW_WAVE : paintLook == LOOK_CORDEL ? 1 : MEADOW_NOTE);
   }
   if (isLight) {
      CGColorRef ink = createRegionInk(CGColorGetAlpha(fill));

      CGContextSetFillColorWithColor(ctx, ink);
      CGColorRelease(ink);
      if (paintLook == LOOK_CORDEL) {
         // Dark notes would be lost on the black figures, so they get the red of a second block.
         CGContextSetRGBFillColor(ctx, 0.74, 0.22, 0.14, 1);
      }
   } else if (regionShape) {
      CGContextBeginPath(ctx);
      CGContextAddPath(ctx, regionShape);
      CGContextClip(ctx);
      CGContextSetAlpha(ctx, 0.5);
   }
   CGContextFillRects(ctx, rects, count);
   CGContextRestoreGState(ctx);
}

// Whether a color is the pale tint of a folder. The paper itself is warmer than it is green or blue.
static BOOL isFolderTint(CGColorRef color) {
   const CGFloat *c = CGColorGetComponents(color);
   CGFloat away = 0;

   if (CGColorGetNumberOfComponents(color) != 4 || c[3] < 1 || 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2] < 0.6) {
      return NO;
   }
   for (int i = 0; i < 3; i++) {
      away = fmax(away, fabs((c[i] - TRACK_PAPER[i]) - (c[1] - TRACK_PAPER[1])));
   }
   return away > FOLDER_SPREAD;
}

/**
 * Fills a rectangle. Bar lines and dividers are rectangles with no thickness to speak of, and
 * become faint. The bright strip over a selected region becomes a pencil line around the exact
 * box of the region.
 *
 * @param ctx CGContextRef - the drawing context
 * @param rect CGRect - the rectangle
 */
static void interposeFillRect(CGContextRef ctx, CGRect rect) {
   CGFloat thin, length;
   CGColorRef fill;

   if (paintStrength <= 0 || !isLogicCaller(__builtin_return_address(0))) {
      CGContextFillRect(ctx, rect);
      return;
   }
   thin = fmin(fabs(rect.size.width), fabs(rect.size.height));
   length = fmax(fabs(rect.size.width), fabs(rect.size.height));
   fill = fillColorOf ? fillColorOf(ctx) : NULL;
   traceDraw("rect", rect.size, fill && CGColorGetNumberOfComponents(fill) == 4 ? CGColorGetComponents(fill) : NULL);
   if (isRegionPass(ctx) && isSelectionStrip(rect) && isInRegionCode()) {
      drawPencilBox(ctx, regionBox);
      return;
   }
   if (isRegionPass(ctx) && fill && isInRegionCode()) {
      fillInRegion(ctx, &rect, 1, fill, NO);
      return;
   }
   if (thin <= HAIRLINE_MAX && useLines && length >= HAIRLINE_LENGTH) {
      CGContextSaveGState(ctx);
      CGContextSetAlpha(ctx, HAIRLINE_ALPHA);
      CGContextFillRect(ctx, rect);
      CGContextRestoreGState(ctx);
      return;
   }
   if (fill && isFolderTint(fill) && isCalledBy("WholePatt", 1)) {
      const CGFloat *c = CGColorGetComponents(fill);
      CGFloat mixed[4] = { 0, 0, 0, 1 };
      CGColorRef paper;

      for (int i = 0; i < 3; i++) {
         mixed[i] = TRACK_PAPER[i] + (c[i] - TRACK_PAPER[i]) * FOLDER_TINT;
      }
      paper = CGColorCreate(srgbSpace, mixed);
      CGContextSaveGState(ctx);
      CGContextSetFillColorWithColor(ctx, paper);
      CGContextFillRect(ctx, rect);
      CGContextRestoreGState(ctx);
      CGColorRelease(paper);
      return;
   }
   CGContextFillRect(ctx, rect);
}

static void interposeFillRects(CGContextRef ctx, const CGRect *rects, size_t count) {
   CGRect first = count && rects ? rects[0] : CGRectZero;
   CGFloat thin = fmin(fabs(first.size.width), fabs(first.size.height)), length = fmax(fabs(first.size.width), fabs(first.size.height));

   if (paintStrength > 0 && isLogicCaller(__builtin_return_address(0))) {
      CGColorRef fill = fillColorOf ? fillColorOf(ctx) : NULL;

      traceDraw("many-rects", first.size, fill && CGColorGetNumberOfComponents(fill) == 4 ? CGColorGetComponents(fill) : NULL);
      if (isRegionPass(ctx) && fill && isInRegionCode()) {
         BOOL isWave = isCalledBy("CScalWave", 3);

         if (isWave || (!isLightColor(fill) && isCalledBy("DrawMatrixNotes", 3))) {
            noteLoudness(ctx, rects, count, !isWave);
         }
         fillInRegion(ctx, rects, count, fill, isWave);
         return;
      }
      if (thin <= HAIRLINE_MAX && useLines && length >= 10 && isCalledBy("DrawTracksGrid", 6)) {
         CGContextSaveGState(ctx);
         CGContextSetAlpha(ctx, GRID_ALPHA);
         CGContextFillRects(ctx, rects, count);
         CGContextRestoreGState(ctx);
         return;
      }
   }
   CGContextFillRects(ctx, rects, count);
}

static void interposeSegments(CGContextRef ctx, const CGPoint *points, size_t count) {
   if (paintStrength > 0 && count >= 2 && isLogicCaller(__builtin_return_address(0))) {
      CGSize size = CGSizeMake(fabs(points[1].x - points[0].x), fabs(points[1].y - points[0].y));

      traceDraw("segments", size, NULL);
      if (fmax(size.width, size.height) >= HAIRLINE_LENGTH && useLines && fmin(size.width, size.height) < HAIRLINE_MAX && !(isRegionPass(ctx) && isInRegionCode())) {
         CGContextSaveGState(ctx);
         CGContextSetAlpha(ctx, HAIRLINE_ALPHA);
         CGContextStrokeLineSegments(ctx, points, count);
         CGContextRestoreGState(ctx);
         return;
      }
   }
   CGContextStrokeLineSegments(ctx, points, count);
}

static void interposeStrokePath(CGContextRef ctx) {
   if (paintStrength > 0 && isLogicCaller(__builtin_return_address(0))) {
      CGRect box = CGContextGetPathBoundingBox(ctx);

      traceDraw("stroke-path", box.size, NULL);
      if (fmax(box.size.width, box.size.height) >= HAIRLINE_LENGTH && useLines && fmin(box.size.width, box.size.height) < HAIRLINE_MAX && !(isRegionPass(ctx) && isInRegionCode())) {
         CGContextSaveGState(ctx);
         CGContextSetAlpha(ctx, HAIRLINE_ALPHA);
         CGContextStrokePath(ctx);
         CGContextRestoreGState(ctx);
         return;
      }
   }
   CGContextStrokePath(ctx);
}

/**
 * Whether a shape is the arc between the middle and the pointer of a track header pan knob. Logic
 * fills it as a wedge that the solid knob covers. The ensō is hollow, so the wedge would show.
 *
 * @param size CGSize - the size of the shape
 * @return BOOL - YES if it is the arc
 */
static BOOL isPanArc(CGSize size) {
   ImageRange none = { 0, 0 };

   return fmax(size.width, size.height) <= KNOB_IMAGE_SIZE + 2
      && (isCalledFrom(arrangeKnobDraw, none) || (isCalledFrom(panKnobDraw, none) && isCalledBy("TrackHeader", 20)));
}

static void interposeFillPath(CGContextRef ctx) {
   if (paintStrength > 0 && isLogicCaller(__builtin_return_address(0))) {
      CGSize size = CGContextGetPathBoundingBox(ctx).size;

      traceDraw("fill-path", size, NULL);
      if (isPanArc(size)) {
         CGContextBeginPath(ctx);
         return;
      }
   }
   CGContextFillPath(ctx);
}

static void interposeEOFillPath(CGContextRef ctx) {
   if (paintStrength > 0 && isLogicCaller(__builtin_return_address(0))) {
      CGSize size = CGContextGetPathBoundingBox(ctx).size;

      traceDraw("eofill-path", size, NULL);
      if (isPanArc(size)) {
         CGContextBeginPath(ctx);
         return;
      }
   }
   CGContextEOFillPath(ctx);
}

static IMP origBezierFill;

static void hookBezierFill(NSBezierPath *self, SEL sel) {
   if (paintStrength > 0 && isLogicCaller(__builtin_return_address(0)) && !self.isEmpty) {
      CGSize size = self.bounds.size;

      traceDraw("bezier-fill", size, NULL);
      if (isPanArc(size)) {
         return;
      }
   }
   ((void (*)(id, SEL))origBezierFill)(self, sel);
}

static void interposeDrawImage(CGContextRef ctx, CGRect rect, CGImageRef image) {
   if (paintStrength > 0 && isLogicCaller(__builtin_return_address(0))) {
      traceDraw("image", rect.size, NULL);
   }
   CGContextDrawImage(ctx, rect, image);
}

/**
 * Makes a line of text. Logic writes most labels this way, so this is where they turn into
 * handwriting. The new font goes in before the layout, so Logic measures and cuts the text right.
 *
 * @param text CFAttributedStringRef - the text
 * @return CTLineRef - a retained line
 */
static CTLineRef interposeLineCreate(CFAttributedStringRef text) {
   if (paintStrength > 0 && hasHandFont && text && isLogicCaller(__builtin_return_address(0))) {
      NSMutableAttributedString *written = [(__bridge NSAttributedString *)text mutableCopy];
      NSString *key = (__bridge NSString *)kCTFontAttributeName;

      [(__bridge NSAttributedString *)text enumerateAttribute:key inRange:NSMakeRange(0, written.length) options:0 usingBlock:^(id font, NSRange range, BOOL *stop) {
         if ([font isKindOfClass:[NSFont class]]) {
            [written addAttribute:key value:handFont(font) range:range];
         }
      }];
      return CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)written);
   }
   return CTLineCreateWithAttributedString(text);
}

// Whether a line of text is light, by its own color or else by the fill color of the context.
static BOOL isLineLight(CTLineRef line, CGContextRef ctx) {
   CFArrayRef runs = CTLineGetGlyphRuns(line);
   CGColorRef color = NULL;

   if (runs && CFArrayGetCount(runs) > 0) {
      color = (CGColorRef)CFDictionaryGetValue(CTRunGetAttributes(CFArrayGetValueAtIndex(runs, 0)), kCTForegroundColorAttributeName);
   }
   color = color ?: (fillColorOf ? fillColorOf(ctx) : NULL);
   return color && isLightColor(color);
}

/**
 * Whether a line of text is the name of a region in the Tracks area. The names on regions come
 * from the region code, and the faint ones of regions inside a stack straight from the track rows.
 * The editors have views of their own, so they keep the names. Automation values stay too.
 *
 * @return BOOL - YES if it is a name
 */
static BOOL isRegionName(void) {
   if (!NSThread.isMainThread || ![NSStringFromClass(NSView.focusView.class) hasPrefix:@"ArrangeContents"]) {
      return NO;
   }
   return (isInRegionCode() || isCalledBy("WholePatt", 4)) && !isCalledBy("utomation", 8);
}

/**
 * Draws a line of text, and maps the gray of the marker names in the ruler. Logic gives these
 * names a fixed white, so no color hook sees it. The text becomes a clip, and a fill in the
 * mapped gray paints the glyphs.
 *
 * @param line CTLineRef - the line of text
 * @param ctx CGContextRef - the drawing context
 */
static void interposeLineDraw(CTLineRef line, CGContextRef ctx) {
   uintptr_t caller = (uintptr_t)__builtin_return_address(0) & ADDRESS_MASK;
   CFArrayRef runs = NULL;
   CGColorRef text = NULL, rgb = NULL;
   const CGFloat *c = NULL;

   if (paintStrength > 0 && !useNames && isLogicCaller(__builtin_return_address(0)) && isRegionName()) {
      return;
   }
   if (paintStrength > 0 && useInk && isLogicCaller(__builtin_return_address(0)) && isLineLight(line, ctx)) {
      BOOL isName = isRegionPass(ctx) && isInRegionCode(), isGhost = !isName && isCalledBy("WholePatt", 4);

      if (isName || isGhost) {
         CGFloat walnut[4] = { INK[0], INK[1], INK[2], isName ? 0.95 : GHOST_ALPHA };
         CGColorRef ink = CGColorCreate(srgbSpace, walnut);
         CGPoint end;

         CGContextSaveGState(ctx);
         CGContextSetTextDrawingMode(ctx, kCGTextClip);
         CTLineDraw(line, ctx);
         end = CGContextGetTextPosition(ctx);
         CGContextSetFillColorWithColor(ctx, ink);
         CGContextFillRect(ctx, CGContextGetClipBoundingBox(ctx));
         CGContextRestoreGState(ctx);
         CGContextSetTextPosition(ctx, end.x, end.y);
         CGColorRelease(ink);
         return;
      }
   }
   if (caller >= textDraw.start && caller < textDraw.end && isCalledFrom(rulerMarkerDraw, (ImageRange){ 0, 0 })) {
      runs = CTLineGetGlyphRuns(line);
   }
   if (runs && CFArrayGetCount(runs) > 0) {
      text = (CGColorRef)CFDictionaryGetValue(CTRunGetAttributes(CFArrayGetValueAtIndex(runs, 0)), kCTForegroundColorAttributeName);
   }
   if (text) {
      rgb = CGColorCreateCopyByMatchingToColorSpace(srgbSpace, kCGRenderingIntentDefault, text, NULL);
      c = rgb && CGColorGetNumberOfComponents(rgb) == 4 ? CGColorGetComponents(rgb) : NULL;
   }
   if (c && isGrayish(c[0], c[1], c[2])) {
      CGFloat values[4] = { 0, 0, 0, c[3] };
      CGColorRef mapped;
      CGPoint end;

      tintGray(mapGray((c[0] + c[1] + c[2]) / 3, c[3]), values);
      mapped = CGColorCreate(srgbSpace, values);

      CGContextSaveGState(ctx);
      CGContextSetTextDrawingMode(ctx, kCGTextClip);
      CTLineDraw(line, ctx);
      end = CGContextGetTextPosition(ctx);
      CGContextSetFillColorWithColor(ctx, mapped);
      CGContextFillRect(ctx, CGContextGetClipBoundingBox(ctx));
      CGContextRestoreGState(ctx);
      CGContextSetTextPosition(ctx, end.x, end.y);
      CGColorRelease(mapped);
      CGColorRelease(rgb);
      return;
   }
   if (rgb) {
      CGColorRelease(rgb);
   }
   CTLineDraw(line, ctx);
}

__attribute__((used, section("__DATA,__interpose"))) static struct { const void *replacement; const void *original; } interposeTable[] = {
   { (const void *)interposeFillColor, (const void *)CGContextSetFillColorWithColor },
   { (const void *)interposeThreePart, (const void *)NSDrawThreePartImage },
   { (const void *)interposeDrawPath, (const void *)CGContextDrawPath },
   { (const void *)interposeLineDraw, (const void *)CTLineDraw },
   { (const void *)interposeLineCreate, (const void *)CTLineCreateWithAttributedString },
   { (const void *)interposeFillRGB, (const void *)CGContextSetRGBFillColor },
   { (const void *)interposeStrokeColor, (const void *)CGContextSetStrokeColorWithColor },
   { (const void *)interposeFillRect, (const void *)CGContextFillRect },
   { (const void *)interposeFillRects, (const void *)CGContextFillRects },
   { (const void *)interposeSegments, (const void *)CGContextStrokeLineSegments },
   { (const void *)interposeStrokePath, (const void *)CGContextStrokePath },
   { (const void *)interposeFillPath, (const void *)CGContextFillPath },
   { (const void *)interposeEOFillPath, (const void *)CGContextEOFillPath },
   { (const void *)interposeDrawImage, (const void *)CGContextDrawImage },
};

static id hookCompositeImage(id manager, SEL sel, id description, id context) {
   return recoloredAsset(((id (*)(id, SEL, id, id))origCompositeImage)(manager, sel, description, context), assetStyle(description));
}

static id hookCatalogImage(id manager, SEL sel, id description, id context) {
   return recoloredAsset(((id (*)(id, SEL, id, id))origCatalogImage)(manager, sel, description, context), assetStyle(description));
}

/**
 * Returns text attributes with the color changed to a gray level at the same opacity.
 *
 * @param attributes NSDictionary * - the text attributes
 * @param white CGFloat - the new gray level
 * @return NSDictionary * - the changed attributes
 */
static NSDictionary *attributesWithGray(NSDictionary *attributes, CGFloat white) {
   NSColor *color = attributes[NSForegroundColorAttributeName];
   NSMutableDictionary *copy = [attributes mutableCopy];

   if (!color) {
      return attributes;
   }
   copy[NSForegroundColorAttributeName] = [NSColor colorWithSRGBRed:white green:white blue:white alpha:color.alphaComponent];
   return copy;
}

// Help tags keep their black bubble, so their text must stay white.
#define TOOLTIP_HOOK(fn, orig) \
   static NSDictionary *fn(id view, SEL sel) { \
      return attributesWithGray(((NSDictionary *(*)(id, SEL))orig)(view, sel), 1); \
   }

TOOLTIP_HOOK(hookTooltipLabel, origTooltipLabel)
TOOLTIP_HOOK(hookTooltipValue, origTooltipValue)
TOOLTIP_HOOK(hookTooltipRightValue, origTooltipRightValue)

/**
 * Changes bright gray note text to black, after Logic has processed loaded or pasted text.
 * The dark theme stores notes as white text. Logic changes dark text to white when it loads a
 * note, so notes saved with this theme are still readable without it.
 *
 * @param view NSTextView * - the note text view
 * @param sel SEL - the adjustDarkText selector
 */
static void hookAdjustDarkText(NSTextView *view, SEL sel) {
   NSTextStorage *storage = view.textStorage;

   ((void (*)(id, SEL))origAdjustDarkText)(view, sel);
   [storage enumerateAttribute:NSForegroundColorAttributeName inRange:NSMakeRange(0, storage.length) options:0 usingBlock:^(NSColor *color, NSRange range, BOOL *stop) {
      NSColor *rgb = [color colorUsingColorSpace:NSColorSpace.sRGBColorSpace];

      if (rgb && isGrayish(rgb.redComponent, rgb.greenComponent, rgb.blueComponent) && rgb.brightnessComponent > NOTE_TEXT_MIN) {
         [storage addAttribute:NSForegroundColorAttributeName value:[NSColor colorWithSRGBRed:0 green:0 blue:0 alpha:rgb.alphaComponent] range:range];
      }
   }];
}

// Logic sets the note caret and typing color from a color factory that the hooks do not see.
static void hookSetCaretColor(NSTextView *view, SEL sel, NSColor *color) {
   NSColor *shown = [view isKindOfClass:notesTextView] ? [NSColor blackColor] : color;

   ((void (*)(id, SEL, NSColor *))origSetCaretColor)(view, sel, shown);
}

static void hookSetTypingAttributes(NSTextView *view, SEL sel, NSDictionary *attributes) {
   NSDictionary *shown = [view isKindOfClass:notesTextView] ? attributesWithGray(attributes, 0) : attributes;

   ((void (*)(id, SEL, NSDictionary *))origSetTypingAttributes)(view, sel, shown);
}

typedef id __attribute__((ns_returns_retained)) (*CoderInit)(__attribute__((ns_consumed)) id, SEL, NSCoder *);

/**
 * Returns a component gray mapped for the light theme. Other colors do not change.
 *
 * @param color NSColor * - the original color
 * @param levelMax CGFloat - the highest gray level to map, from 0 to 1
 * @return NSColor * - the mapped color, or the original color
 */
static NSColor *mappedGrayColor(NSColor *color, CGFloat levelMax) {
   NSColor *rgb = color.type == NSColorTypeComponentBased ? [color colorUsingColorSpace:NSColorSpace.sRGBColorSpace] : nil;
   CGFloat level, values[3];

   if (!rgb || !isGrayish(rgb.redComponent, rgb.greenComponent, rgb.blueComponent)) {
      return color;
   }
   level = (rgb.redComponent + rgb.greenComponent + rgb.blueComponent) / 3;
   if (level > levelMax) {
      return color;
   }
   tintGray(mapGray(level, rgb.alphaComponent), values);
   return [NSColor colorWithSRGBRed:values[0] green:values[1] blue:values[2] alpha:rgb.alphaComponent];
}

/**
 * Decodes a nib object, and maps a literal gray cell color. Nib colors never reach the factory
 * hooks. Colors with other keys stay, because the transport progress bar turns black.
 *
 * @param decoder NSCoder * - the nib decoder
 * @param sel SEL - the decodeObjectForKey: selector
 * @param key NSString * - the key to decode
 * @return id - the object to use
 */
static id hookNibDecode(NSCoder *decoder, SEL sel, NSString *key) {
   id decoded = ((id (*)(id, SEL, NSString *))origNibDecode)(decoder, sel, key);
   BOOL isCellColor = [key isEqualToString:@"NSTextColor"] || [key isEqualToString:@"NSBackgroundColor"];

   if (paintStrength > 0 && useNibHand && [decoded isKindOfClass:[NSFont class]]) {
      return handFont(decoded);
   }
   if (!isCellColor || ![decoded isKindOfClass:[NSColor class]]) {
      return decoded;
   }
   return mappedGrayColor(decoded, 1);
}

/**
 * Maps a literal gray text field background that Logic sets in code, for example the track
 * rename field. Only dark grays change, because a color from the factory hooks is already light.
 *
 * @param field NSTextField * - the text field
 * @param sel SEL - the setBackgroundColor: selector
 * @param color NSColor * - the new background color
 */
static void hookFieldBackground(NSTextField *field, SEL sel, NSColor *color) {
   NSColor *mapped = isLogicCaller(__builtin_return_address(0)) ? mappedGrayColor(color, FIELD_DARK_MAX) : color;

   ((void (*)(id, SEL, NSColor *))origFieldBackground)(field, sel, mapped);
}

/**
 * Maps the same literal gray when Logic also gives it to the cell of the field. The cell puts
 * it behind each character in the field editor, so unselected text was black on dark gray.
 *
 * @param cell NSCell * - the MATextFieldCell
 * @param sel SEL - the setNSBackgroundColor: selector
 * @param color NSColor * - the new text background color
 */
static void hookCellBackground(NSCell *cell, SEL sel, NSColor *color) {
   NSColor *mapped = isLogicCaller(__builtin_return_address(0)) ? mappedGrayColor(color, FIELD_DARK_MAX) : color;

   ((void (*)(id, SEL, NSColor *))origCellBackground)(cell, sel, mapped);
}

/**
 * Maps a dark appearance that a nib stores. Decoding skips +[NSAppearance appearanceNamed:].
 *
 * @param appearance NSAppearance * - the object being decoded
 * @param sel SEL - the initWithCoder: selector
 * @param coder NSCoder * - the decoder
 * @return id - the appearance to use
 */
static id __attribute__((ns_returns_retained)) hookAppearanceDecode(__attribute__((ns_consumed)) NSAppearance *appearance, SEL sel, NSCoder *coder) {
   NSAppearance *decoded = ((CoderInit)origAppearanceDecode)(appearance, sel, coder);

   return [decoded.name isEqualToString:NSAppearanceNameDarkAqua] ? trueAqua : decoded;
}

// AppKit blends the header with plus darker under VibrantLight, which paints a black bar.
static void hookHeaderDraw(NSView *view, SEL sel, NSRect rect) {
   if (view.appearance != trueAqua) {
      view.appearance = trueAqua;
   }
   ((void (*)(id, SEL, NSRect))origHeaderDraw)(view, sel, rect);
}

/**
 * Returns a white copy of a glyph, made once per image.
 *
 * @param image NSImage * - the glyph
 * @return NSImage * - the white copy
 */
static NSImage *whiteGlyph(NSImage *image) {
   NSImage *white = objc_getAssociatedObject(image, &whiteKey);

   if (!white) {
      white = [NSImage imageWithSize:image.size flipped:NO drawingHandler:^BOOL(NSRect rect) {
         [image drawInRect:rect];
         [[NSColor colorWithSRGBRed:1 green:1 blue:1 alpha:1] set];
         NSRectFillUsingOperation(rect, NSCompositingOperationSourceAtop);
         return YES;
      }];
      objc_setAssociatedObject(image, &whiteKey, white, OBJC_ASSOCIATION_RETAIN);
   }
   return white;
}

static BOOL isColored(NSColor *color) {
   NSColor *rgb = [color colorUsingColorSpace:NSColorSpace.sRGBColorSpace];

   return rgb && !isGrayish(rgb.redComponent, rgb.greenComponent, rgb.blueComponent);
}

// Glyphs are tinted with label colors, which are black here. Active colored buttons keep their
// fill, so their glyphs must stay white. Neutral fills stay light, and need a dark glyph.
static void hookToolbarImage(NSButtonCell *cell, SEL sel, NSImage *image, NSRect frame, NSView *view) {
   BOOL isActive = cell.state == NSControlStateValueOn && isColored(object_getIvar(cell, toolbarOnColor));

   ((void (*)(id, SEL, NSImage *, NSRect, NSView *))origToolbarImage)(cell, sel, isActive ? whiteGlyph(image) : image, frame, view);
}

// Inactive windows draw these buttons without the colored fill.
static void hookButtonImage(NSButtonCell *cell, SEL sel, NSImage *image, NSRect frame, NSButton *view) {
   BOOL isButton = [view isKindOfClass:[NSButton class]] && view.window.isMainWindow;
   BOOL isActive = isButton && cell.state == NSControlStateValueOn && isColored(view.bezelColor);

   ((void (*)(id, SEL, NSImage *, NSRect, NSView *))origButtonImage)(cell, sel, isActive ? whiteGlyph(image) : image, frame, view);
}

/**
 * Answers a request for a design of a font, such as the rounded one. Only the system font has
 * designs. For the handwriting the answer is nil, and Logic puts it in a dictionary unchecked,
 * which stops its main window from opening. The same font is a safe answer.
 */
static NSFontDescriptor *hookFontDesign(NSFontDescriptor *descriptor, SEL sel, NSString *design) {
   return ((NSFontDescriptor *(*)(id, SEL, NSString *))origFontDesign)(descriptor, sel, design) ?: descriptor;
}

// A sheet of paper over a window. It never takes a click, and it is not in the accessibility tree.
@interface FikaPaperView : NSView
@end

@implementation FikaPaperView
- (NSView *)hitTest:(NSPoint)point {
   return nil;
}
- (BOOL)isAccessibilityElement {
   return NO;
}
- (BOOL)isOpaque {
   return NO;
}
@end

/**
 * Lays paper grain and soft corner washes over the content of a large window. The frame view of a
 * window moves its title when it gets a new subview, so the paper goes in the content view. AppKit
 * removes foreign layers from its own views, so this is a view with its own layers. The display
 * hardware mixes them, so a moving playhead costs no redraw.
 *
 * @param window NSWindow * - the window
 */
static void layPaper(NSWindow *window) {
   static CGImageRef bloom;
   static NSColor *grain;
   static dispatch_once_t once;
   NSView *root = window.contentView;
   NSView *paper = objc_getAssociatedObject(window, &paperKey);
   NSSize size = window.frame.size;

   if (paper && paper.superview == root) {
      if (root.subviews.lastObject != paper) {
         [root addSubview:paper positioned:NSWindowAbove relativeTo:nil];
      }
      return;
   }
   if (!root || size.width < PAPER_WINDOW_WIDTH || size.height < PAPER_WINDOW_HEIGHT || !(window.styleMask & NSWindowStyleMaskTitled)) {
      return;
   }
   if ([window isKindOfClass:[NSPanel class]] || [NSStringFromClass(window.class) containsString:@"Plug"]) {
      return;
   }
   dispatch_once(&once, ^{
      CGImageRef tile = createPaintImage(createGrain(paintStrength), GRAIN_SIZE, GRAIN_SIZE);

      bloom = createPaintImage(paintLook == LOOK_MEADOW ? createSky(paintStrength) : paintLook == LOOK_CORDEL ? createPulp(paintStrength) : createBloom(paintStrength), BLOOM_WIDTH, BLOOM_HEIGHT);
      if (tile) {
         grain = [NSColor colorWithPatternImage:[[NSImage alloc] initWithCGImage:tile size:NSMakeSize(GRAIN_POINTS, GRAIN_POINTS)]];
         CGImageRelease(tile);
      }
   });
   paper = [[FikaPaperView alloc] initWithFrame:root.bounds];
   paper.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
   paper.layer = [CALayer layer];
   paper.wantsLayer = YES;
   for (int i = 0; i < 2; i++) {
      CALayer *layer = [CALayer layer];

      layer.actions = @{ @"bounds": [NSNull null], @"position": [NSNull null], @"contents": [NSNull null] };
      layer.frame = paper.layer.bounds;
      layer.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
      if (i == 0) {
         layer.contents = (__bridge id)bloom;
      } else {
         layer.backgroundColor = grain.CGColor;
      }
      [paper.layer addSublayer:layer];
   }
   // Adding a view can send a window notification, which comes back here.
   objc_setAssociatedObject(window, &paperKey, paper, OBJC_ASSOCIATION_RETAIN);
   [root addSubview:paper positioned:NSWindowAbove relativeTo:nil];
   trace("paper on %s %.0fx%.0f content %.0fx%.0f", NSStringFromClass(window.class).UTF8String, size.width, size.height, root.bounds.size.width, root.bounds.size.height);
}

/**
 * Gives the labels and buttons of a view the handwriting font.
 *
 * @param view NSView * - the view
 * @param depth int - how deep this view is, to stop at some point
 */
static void writeControls(NSView *view, int depth) {
   if ([view isKindOfClass:[NSTextField class]] || [view isKindOfClass:[NSButton class]] || [view isKindOfClass:[NSSegmentedControl class]]) {
      NSControl *control = (NSControl *)view;
      NSFont *font = control.font, *hand = font ? handFont(font) : nil;

      if (hand && hand != font) {
         control.font = hand;
      }
   }
   for (NSView *child in depth < 24 ? view.subviews : @[]) {
      writeControls(child, depth + 1);
   }
}

/**
 * Lays the paper on a window after Logic has finished with it. An error here must never reach
 * Logic, because an exception on the way out would stop the window from opening.
 *
 * @param window NSWindow * - the window
 */
static void paintWindow(NSWindow *window) {
   __weak NSWindow *later = window;

   if (!usePaper) {
      return;
   }
   dispatch_async(dispatch_get_main_queue(), ^{
      NSWindow *target = later;

      @try {
         if (target.isVisible) {
            layPaper(target);
            if (useNibHand && objc_getAssociatedObject(target, &paperKey)) {
               writeControls(target.contentView, 0);
            }
         }
      } @catch (NSException *error) {
         trace("paper failed: %s", error.reason.UTF8String);
      }
   });
}

// Lists the classes, frames and fonts of the views, but none of their text.
static void listViews(NSView *view, int depth, NSMutableString *out, int *lines) {
   NSFont *font = [view respondsToSelector:@selector(font)] ? [(id)view font] : nil;

   if (*lines >= VIEW_LINES_MAX || view.isHidden) {
      return;
   }
   *lines += 1;
   [out appendFormat:@"%*s%@ %.0f,%.0f %.0fx%.0f%@\n", depth * 2, "", view.class, view.frame.origin.x, view.frame.origin.y, view.frame.size.width, view.frame.size.height,
      [font isKindOfClass:[NSFont class]] ? [NSString stringWithFormat:@" font=%@ %.1f", font.fontName, font.pointSize] : @""];
   for (NSView *child in view.subviews) {
      listViews(child, depth + 1, out, lines);
   }
}

// Saves the notes of trace beside the color list cache.
static void saveTraceText(void) {
   NSString *dir = [NSHomeDirectory() stringByAppendingPathComponent:COLOR_CACHE_DIR];

   [traceText writeToFile:[dir stringByAppendingPathComponent:@"fika-trace.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
}

static void writeTrace(void) {
   NSString *dir = [NSHomeDirectory() stringByAppendingPathComponent:COLOR_CACHE_DIR];
   NSMutableString *views = [NSMutableString string];
   int lines = 0;

   for (NSWindow *window in NSApp.windows) {
      [views appendFormat:@"WINDOW %@ visible=%d main=%d %.0fx%.0f\n", window.class, window.isVisible, window.isMainWindow, window.frame.size.width, window.frame.size.height];
      if (window.isVisible && objc_getAssociatedObject(window, &paperKey)) {
         listViews(window.contentView.superview, 0, views, &lines);
      }
   }
   if (views.length > 0) {
      [views writeToFile:[dir stringByAppendingPathComponent:@"fika-views.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
   }
   saveTraceText();
}

static NSString *besideLibrary(NSString *file) {
   Dl_info info;

   return dladdr((const void *)besideLibrary, &info) ? [[@(info.dli_fname) stringByDeletingLastPathComponent] stringByAppendingPathComponent:file] : nil;
}

// Reads the names of the parts to leave out: hand, labels, paper, ink or lines.
static void readSwitches(void) {
   NSString *text = [NSString stringWithContentsOfFile:besideLibrary(@"fika-switches.txt") encoding:NSUTF8StringEncoding error:nil];

   usePaper = ![text containsString:@"no paper"];
   useNibHand = ![text containsString:@"no labels"];
   useInk = ![text containsString:@"no ink"];
   useLines = ![text containsString:@"no lines"];
   useSwell = ![text containsString:@"no swell"];
   useNames = [text containsString:@"show names"];
   trace("switches paper %d labels %d ink %d lines %d", usePaper, useNibHand, useInk, useLines);
   isContentDark = useInk;
   if ([text containsString:@"no hand"]) {
      hasHandFont = NO;
   }
}

/**
 * Notes each exception with the functions that led to it, and saves the notes at once. Logic
 * catches most exceptions itself, so without this a failed window leaves no sign.
 */
static id noteException(id error) {
   static int count = 0;
   NSException *exception = [error isKindOfClass:[NSException class]] ? error : nil;

   if (exception && count < 25) {
      void *frames[24];
      int depth = backtrace(frames, 24);

      count += 1;
      // A missing font is the likely cause, so the next try goes ahead without handwriting.
      if (NSThread.isMainThread && [exception.reason containsString:@"nil object"]) {
         hasHandFont = NO;
         trace("handwriting off after an error");
      }
      trace("EXCEPTION %.100s: %.300s", exception.name.UTF8String, exception.reason.UTF8String);
      for (int i = 1; i < depth; i++) {
         Dl_info info;
         const char *name = symbolAt((uintptr_t)frames[i] & ADDRESS_MASK);

         if (name || dladdr(frames[i], &info)) {
            trace("   at %.120s", name ?: info.dli_sname ?: info.dli_fname);
         }
      }
      saveTraceText();
   }
   return error;
}

/**
 * Loads the handwriting font from the folder of this library, for this process only.
 */
static void loadHandFont(void) {
   NSString *path = besideLibrary(HAND_FONT_FILE);

   CTFontManagerRegisterFontsForURL((__bridge CFURLRef)[NSURL fileURLWithPath:path], kCTFontManagerScopeProcess, NULL);
   hasHandFont = [NSFont fontWithName:HAND_FONT size:12] != nil;
   trace("hand font %d", hasHandFont);
}

static void watchWindows(void) {
   NSNotificationCenter *center = NSNotificationCenter.defaultCenter;

   // Logic can show a window without the order method that the theme hooks.
   for (NSNotificationName name in @[ NSWindowDidBecomeMainNotification, NSWindowDidBecomeKeyNotification, NSWindowDidResizeNotification ]) {
      [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
         paintWindow(note.object);
      }];
   }
   for (NSNotificationName name in @[ NSApplicationDidResignActiveNotification, NSApplicationWillTerminateNotification ]) {
      [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
         writeTrace();
      }];
   }
}

// The macOS 26 title bar is glass, which is white in Aqua and near black in DarkAqua. A
// transparent title bar shows the window background. The main window uses the mapped
// BackgroundViewControlbar color. The editor windows use the system windowBackgroundColor,
// which the light theme does not map, so they get BackgroundViewControlbar too. Classic mode
// keeps the dark system gray, so it does not change the window background.
static void hookOrderWindow(NSWindow *window, SEL sel, NSWindowOrderingMode place, NSInteger other) {
   if (place != NSWindowOut && (window.styleMask & NSWindowStyleMaskTitled) && !window.titlebarAppearsTransparent) {
      window.titlebarAppearsTransparent = YES;
      if (!isClassic && [window.backgroundColor isEqual:NSColor.windowBackgroundColor]) {
         window.backgroundColor = [NSColor colorNamed:@"BackgroundViewControlbar"];
      }
   }
   ((void (*)(id, SEL, NSWindowOrderingMode, NSInteger))origOrderWindow)(window, sel, place, other);
   if (paintStrength > 0 && place != NSWindowOut && (window.styleMask & NSWindowStyleMaskTitled)) {
      paintWindow(window);
   }
}

// Legacy scroller tracks are transparent and show the clip view background. Some Logic scroll
// views, for example in the Piano Roll, use the system controlBackgroundColor, which is white.
static NSColor *hookClipBackground(NSClipView *view, SEL sel) {
   NSColor *color = ((NSColor *(*)(id, SEL))origClipBackground)(view, sel);

   return [color isEqual:NSColor.controlBackgroundColor] ? scaledControlBackground : color;
}

// On macOS 26, the toolbar groups sit on glass platters, which are near white in Aqua. On a
// gray title bar they stand out, so the glass becomes partly transparent. A glass container
// above the platters renders all of them, so the opacity goes on that container. The buttons are
// not inside it. A tint, or an opacity on a platter, does not change the lightness.
static void hookPlatterLayout(NSView *platter, SEL sel) {
   NSView *glass = platter.superview.superview;

   if ([glass isKindOfClass:objc_getClass("NSGlassContainerView")] && glass.alphaValue != PLATTER_ALPHA) {
      glass.alphaValue = PLATTER_ALPHA;
   }
   ((void (*)(id, SEL))origPlatterLayout)(platter, sel);
}

/* A hook that is skipped must be counted, not passed to the runtime as null. (20.11.2026) */
static int hooksInstalled;
static int hooksSkipped;
static char skippedNames[512];

/**
 * Counts a hook that was not installed, and adds its name to the list for reportStart.
 *
 * @param name const char * - the class name
 * @param selector const char * - the selector name
 */
static void noteSkipped(const char *name, const char *selector) {
   size_t used = strlen(skippedNames);

   if (used + strlen(name) + strlen(selector) + 3 < sizeof(skippedNames)) {
      if (used) {
         strcat(skippedNames, " ");
      }
      strcat(skippedNames, name);
      strcat(skippedNames, ".");
      strcat(skippedNames, selector);
   }
   hooksSkipped++;
}

/**
 * Logs the installed hooks and the settings, so that a broken installation is visible. It logs
 * when a hook is missing, or always if LP_DEBUG is set.
 */
static void reportStart(void) {
   if (hooksSkipped || getenv("LP_DEBUG")) {
      NSLog(@"I See Logic Pro: Logic Pro %@ build %@, %d hook%s, %d skipped, "
            @"lightness %.2f, middle grays %.2f, contrast %.1f, palette %@%s%s",
            NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"?",
            NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] ?: @"?",
            hooksInstalled, hooksInstalled == 1 ? "" : "s", hooksSkipped,
            surfaceMax, grayGamma, textContrast,
            isClassic ? @"classic" : @"light",
            hooksSkipped ? ": " : "",
            hooksSkipped ? skippedNames : "");
   }
}

/**
 * Replaces an instance method and counts the result. A missing class or method is skipped.
 *
 * @param cls Class - the class, or Nil
 * @param sel SEL - the selector
 * @param hook IMP - the new implementation
 * @return IMP - the old implementation, or NULL if the hook was skipped
 */
static IMP swapInstanceMethod(Class cls, SEL sel, IMP hook) {
   Method method = cls ? class_getInstanceMethod(cls, sel) : NULL;
   IMP original;

   if (!method) {
      noteSkipped(class_getName(cls) ?: "?", sel_getName(sel));
      return NULL;
   }
   original = method_getImplementation(method);
   hooksInstalled++;
   /* class_getInstanceMethod also finds inherited methods. Replacing the implementation
      would then change the parent class for every subclass, so the method is added to this
      class first; that fails when the class implements the method itself. (22.11.2026) */
   if (class_addMethod(cls, sel, hook, method_getTypeEncoding(method))) {
      return original;
   }
   return method_setImplementation(method, hook);
}

/**
 * Replaces a class method and counts the result. A missing class or method is skipped.
 *
 * @param cls Class - the class, or Nil
 * @param sel SEL - the selector
 * @param hook IMP - the new implementation
 * @return IMP - the old implementation, or NULL if the hook was skipped
 */
static IMP swapClassMethod(Class cls, SEL sel, IMP hook) {
   Method method = cls ? class_getClassMethod(cls, sel) : NULL;
   IMP original;

   if (!method) {
      noteSkipped(class_getName(cls) ?: "?", sel_getName(sel));
      return NULL;
   }
   original = method_getImplementation(method);
   hooksInstalled++;
   /* A class method lives on the metaclass, so that is where it is added. */
   if (class_addMethod(object_getClass(cls), sel, hook, method_getTypeEncoding(method))) {
      return original;
   }
   return method_setImplementation(method, hook);
}

static void renderTest(void) {
   int delay = getenv("LP_DELAY") ? atoi(getenv("LP_DELAY")) : 30;

   dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)delay * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
      int index = 0;
      NSMutableString *log = [NSMutableString stringWithFormat:@"app=%@ effective=%@ recolored=%d\n", NSApp.appearance.name, NSApp.effectiveAppearance.name, recoloredImages];

      for (NSWindow *w in NSApp.windows) {
         NSView *root = w.contentView.superview ?: w.contentView;
         NSBitmapImageRep *rep = w.isVisible ? [root bitmapImageRepForCachingDisplayInRect:root.bounds] : nil;

         if (rep) {
            [root cacheDisplayInRect:root.bounds toBitmapImageRep:rep];
            [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[outDir stringByAppendingFormat:@"/window-%d.png", index] atomically:YES];
            [log appendFormat:@"%@ '%@' effective=%@\n", w.class, w.title, w.effectiveAppearance.name];
            index += 1;
         }
      }
      [log writeToFile:[outDir stringByAppendingPathComponent:@"theme.log"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
      _exit(0); // Quits with no save prompt, because the test project is a scratch copy.
   });
}

/**
 * Reads a number from the environment, or else from the launcher preferences, and clamps it.
 *
 * @param envName const char * - the environment variable, which wins over the preferences
 * @param key NSString * - the key in SETTINGS_DOMAIN
 * @param fallback double - the value if neither source has one
 * @param low double - the lowest allowed value
 * @param high double - the highest allowed value
 * @return double - the value
 */
static double readSetting(const char *envName, NSString *key, double fallback, double low, double high) {
   id stored = [[[NSUserDefaults alloc] initWithSuiteName:SETTINGS_DOMAIN] objectForKey:key];
   double value = fallback;

   if (getenv(envName)) {
      value = atof(getenv(envName));
   } else if ([stored respondsToSelector:@selector(doubleValue)]) {
      value = [stored doubleValue];
   }
   return fmin(high, fmax(low, value));
}

/**
 * Sets the tint from three numbers from 0 to 1, "r,g,b", and scales them so that the largest
 * is 1. A text that is not three numbers leaves the tint as it is.
 *
 * @param text const char * - the tint, or NULL
 */
static void parseTint(const char *text) {
   double r, g, b, top;

   if (!text || sscanf(text, "%lf,%lf,%lf", &r, &g, &b) != 3) {
      return;
   }
   top = fmax(r, fmax(g, b));
   if (top <= 0) {
      return;
   }
   tint[0] = fmax(0, r / top);
   tint[1] = fmax(0, g / top);
   tint[2] = fmax(0, b / top);
   isTinted = tint[0] < 1 || tint[1] < 1 || tint[2] < 1;
}

// LP_TINT wins over the tint that the launcher stores.
static void readTint(void) {
   NSString *stored = [[[NSUserDefaults alloc] initWithSuiteName:SETTINGS_DOMAIN] stringForKey:@"tint"];

   parseTint(getenv("LP_TINT") ?: stored.UTF8String ?: FIKA_TINT);
}

/**
 * Adds the colors in the JSON output of assetutil and their appearances to a shared table.
 *
 * @param output NSData * - the output of assetutil --info
 * @param appearances NSMutableDictionary * - color name to the set of its appearances
 */
static void addColorItems(NSData *output, NSMutableDictionary<NSString *, NSMutableSet *> *appearances) {
   NSArray *items = output ? [NSJSONSerialization JSONObjectWithData:output options:0 error:nil] : nil;

   if (![items isKindOfClass:NSArray.class]) {
      return;
   }
   @synchronized (appearances) {
      for (NSDictionary *item in items) {
         NSString *name;

         if (![item isKindOfClass:NSDictionary.class] || ![item[@"AssetType"] isEqual:@"Color"]) {
            continue;
         }
         name = item[@"Name"];
         if (![name isKindOfClass:NSString.class]) {
            continue;
         }
         if (!appearances[name]) {
            appearances[name] = [NSMutableSet set];
         }
         [appearances[name] addObject:item[@"Appearance"] ?: @"any"];
      }
   }
}

/**
 * Adds the color names of one asset catalog and their appearances to a shared table.
 *
 * @param path NSString * - the .car file
 * @param appearances NSMutableDictionary * - color name to the set of its appearances
 */
static void addCatalogColors(NSString *path, NSMutableDictionary<NSString *, NSMutableSet *> *appearances) {
   NSTask *task = [[NSTask alloc] init];
   NSPipe *pipe = [NSPipe pipe];
   NSData *output;

   task.executableURL = [NSURL fileURLWithPath:ASSETUTIL_PATH];
   task.arguments = @[ @"--info", path ];
   task.standardOutput = pipe;
   task.standardError = [NSFileHandle fileHandleWithNullDevice];
   if (![task launchAndReturnError:nil]) {
      return;
   }
   output = [pipe.fileHandleForReading readDataToEndOfFile];
   [task waitUntilExit];
   addColorItems(output, appearances);
}

/**
 * Lists the Logic Pro catalog colors with one appearance. Only these colors are mapped,
 * because a color with a light appearance already has a light value. The list comes from
 * the cache, or else from assetutil, which takes about one second for all catalogs.
 *
 * @return NSSet * - the color names
 */
static NSSet<NSString *> *listSingleAppearanceNames(void) {
   NSString *contents = [NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"Contents"];
   NSString *build = NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] ?: @"unknown";
   NSString *dir = [NSHomeDirectory() stringByAppendingPathComponent:COLOR_CACHE_DIR];
   NSString *cache = [dir stringByAppendingPathComponent:[NSString stringWithFormat:@"logic-colors-%d-%@.txt", COLOR_LIST_VERSION, build]];
   NSString *saved = [NSString stringWithContentsOfFile:cache encoding:NSUTF8StringEncoding error:nil];
   NSString *frameworks = [contents stringByAppendingPathComponent:@"Frameworks"];
   NSMutableArray<NSString *> *catalogs = [NSMutableArray arrayWithObject:[contents stringByAppendingPathComponent:@"Resources/Assets.car"]];
   NSMutableDictionary<NSString *, NSMutableSet *> *appearances = [NSMutableDictionary dictionary];
   NSMutableArray<NSString *> *names = [NSMutableArray array];

   if (saved.length > 0) {
      return [NSSet setWithArray:[saved componentsSeparatedByString:@"\n"]];
   }
   for (NSString *framework in [NSFileManager.defaultManager contentsOfDirectoryAtPath:frameworks error:nil]) {
      NSString *resources = [frameworks stringByAppendingPathComponent:[framework stringByAppendingPathComponent:@"Versions/A/Resources"]];

      // Plug-in catalog colors stay stock, like the other plug-in colors.
      if (isPlugInPath(resources.fileSystemRepresentation)) {
         continue;
      }

      for (NSString *file in [NSFileManager.defaultManager contentsOfDirectoryAtPath:resources error:nil]) {
         if ([file.pathExtension isEqual:@"car"]) {
            [catalogs addObject:[resources stringByAppendingPathComponent:file]];
         }
      }
   }
   dispatch_apply(catalogs.count, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(size_t i) {
      addCatalogColors(catalogs[i], appearances);
   });
   for (NSString *name in appearances) {
      if (appearances[name].count == 1) {
         [names addObject:name];
      }
   }
   if (names.count > 0) {
      [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
      [[names componentsJoinedByString:@"\n"] writeToFile:cache atomically:YES encoding:NSUTF8StringEncoding error:nil];
   }
   return [NSSet setWithArray:names];
}

__attribute__((constructor)) static void start(void) {
   Class color = [NSColor class];
   Class manager, tooltip;

   // The hooks are only for Logic Pro. This also lets the tests include this file.
   if (![NSBundle.mainBundle.bundleIdentifier isEqual:LOGIC_BUNDLE_ID]) {
      return;
   }
   if (![NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] isEqual:@TESTED_LOGIC_BUILD]) {
      NSLog(@"I See Logic Pro: this Logic Pro build (%@) is not the tested one (%@). "
            @"Run with LP_DEBUG=1 for details, or start Logic Pro without the theme.",
            NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] ?: @"?", @TESTED_LOGIC_BUILD);
   }
   grayGamma = readSetting("LP_GAMMA", @"gamma", FIKA_GAMMA, GAMMA_MIN, GAMMA_MAX);
   surfaceMax = readSetting("LP_SURFACE_MAX", @"surfaceMax", FIKA_SURFACE, SURFACE_MAX_MIN, 1);
   textContrast = readSetting("LP_CONTRAST", @"contrast", FIKA_CONTRAST, TEXT_CONTRAST_MIN, TEXT_CONTRAST_MAX);
   accentDarken = ACCENT_DARKEN * pow(surfaceMax, ACCENT_SURFACE_POWER);
   readTint();
   paintStrength = readSetting("LP_PAINT", @"paint", FIKA_PAINT, 0, 1);
   paintLook = (int)readSetting("LP_LOOK", @"look", LOOK_WATERCOLOR, LOOK_WATERCOLOR, LOOK_CORDEL);
   // The ink is brown, so each mapped gray needs three components.
   isTinted = isTinted || paintStrength > 0;
   srgbSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
   isClassic = readSetting("LP_CLASSIC", @"classic", 0, 0, 1) >= 0.5;
   if (isClassic) {
      origCGColor = swapInstanceMethod(NSClassFromString(@"CUINamedColor"), @selector(cgColor), (IMP)hookCGColor);
      // The dark glass title bar is near black. A transparent title bar shows the classic gray.
      origOrderWindow = swapInstanceMethod([NSWindow class], @selector(orderWindow:relativeTo:), (IMP)hookOrderWindow);
      reportStart();
      if (getenv("LP_OUT")) {
         outDir = [NSString stringWithUTF8String:getenv("LP_OUT")];
         renderTest();
      }
      return;
   }
   singleAppearanceNames = listSingleAppearanceNames();
   trueAqua = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
   snprintf(logicBundlePrefix, sizeof(logicBundlePrefix), "%s/", NSBundle.mainBundle.bundlePath.fileSystemRepresentation);
   _dyld_register_func_for_add_image(addImage);
   // These symbols bound the three arrange view region functions, which are adjacent in Logic.
   regionDrawStart = (uintptr_t)dlsym(RTLD_DEFAULT, "_ZNK9CRegionUI31drawRegionInArrangeViewWithFlexEv");
   regionDrawEnd = (uintptr_t)dlsym(RTLD_DEFAULT, "_ZNK9CRegionUI15drawRegionFrameEv");
   panKnobDraw = functionRange("_ZN19HOTSPOTauknob127Pan5PrintER6U_VARS", "_ZNK19HOTSPOTauknob127Pan7HelpTagER6U_VARS");
   arrangeKnobDraw = functionRange("_ZN26HOTSPOTauknob127PanArrange5PrintER6U_VARS", "_ZNK26HOTSPOTauknob127PanArrange11QuickHelpIDER6U_VARS");
   trackHeaderDraw = functionRange("_Z13DoTrackHeaderR6U_VARS19TPosOneBasedTrackNrxP6CTrackS3_PK16TTrackHeaderDataP5CMSeqPKS2_SA_i", "_Z17DoAllTrackHeadersR6U_VARSP7FENSTERPv");
   textDraw = functionRange("_ZN2GC8drawTextEddPKtmd", "_ZN2GC8drawTextEddPK10__CFStringd");
   rulerMarkerDraw = functionRange("_Z12PrintMarkersR6U_VARSP5CSongP7FENSTERxx19TSignedAbsPureClockb", "_Z18ColoredMarkerAchseP5CSongP7FENSTERxxb");
   threePartDraw = functionRange("MADrawingThreePartImage", "MADrawingTwoPartVerticalImage");
   fillColorOf = dlsym(RTLD_DEFAULT, "CGContextGetFillColorAsColor");

   origAppearanceNamed = swapClassMethod([NSAppearance class], @selector(appearanceNamed:), (IMP)hookAppearanceNamed);
   origAppSetAppearance = swapInstanceMethod([NSApplication class], @selector(setAppearance:), (IMP)hookAppSetAppearance);
   origCGColor = swapInstanceMethod(NSClassFromString(@"CUINamedColor"), @selector(cgColor), (IMP)hookCGColor);
   origCalWhite = swapClassMethod(color, @selector(colorWithCalibratedWhite:alpha:), (IMP)hookCalWhite);
   origDevWhite = swapClassMethod(color, @selector(colorWithDeviceWhite:alpha:), (IMP)hookDevWhite);
   origWhite = swapClassMethod(color, @selector(colorWithWhite:alpha:), (IMP)hookWhite);
   origGenWhite = swapClassMethod(color, @selector(colorWithGenericGamma22White:alpha:), (IMP)hookGenWhite);
   origCalRGB = swapClassMethod(color, @selector(colorWithCalibratedRed:green:blue:alpha:), (IMP)hookCalRGB);
   origDevRGB = swapClassMethod(color, @selector(colorWithDeviceRed:green:blue:alpha:), (IMP)hookDevRGB);
   origRGB = swapClassMethod(color, @selector(colorWithRed:green:blue:alpha:), (IMP)hookRGB);
   origSRGB = swapClassMethod(color, @selector(colorWithSRGBRed:green:blue:alpha:), (IMP)hookSRGB);
   origBlack = swapClassMethod(color, @selector(blackColor), (IMP)hookBlack);
   origWhiteColor = swapClassMethod(color, @selector(whiteColor), (IMP)hookWhiteColor);
   origDarkGray = swapClassMethod(color, @selector(darkGrayColor), (IMP)hookDarkGray);
   origLightGray = swapClassMethod(color, @selector(lightGrayColor), (IMP)hookLightGray);
   origGray = swapClassMethod(color, @selector(grayColor), (IMP)hookGray);
   swapClassMethod(color, @selector(secondaryLabelColor), (IMP)hookSecondaryLabel);
   swapClassMethod(color, @selector(tertiaryLabelColor), (IMP)hookTertiaryLabel);
   manager = objc_getClass("MAAssetManager");
   origCompositeImage = swapInstanceMethod(manager, NSSelectorFromString(@"CompositeImageFromDescription:withContext:"), (IMP)hookCompositeImage);
   origCatalogImage = swapInstanceMethod(manager, NSSelectorFromString(@"UICatalogFromDescription:withContext:"), (IMP)hookCatalogImage);
   origBezierFill = swapInstanceMethod([NSBezierPath class], @selector(fill), (IMP)hookBezierFill);
   origImageDraw = swapInstanceMethod([NSImage class], @selector(drawInRect:fromRect:operation:fraction:respectFlipped:hints:), (IMP)hookImageDraw);
   origRepDraw = swapInstanceMethod([NSImageRep class], @selector(drawInRect:fromRect:operation:fraction:respectFlipped:hints:), (IMP)hookRepDraw);
   origBestRep = swapInstanceMethod([NSImage class], @selector(bestRepresentationForRect:context:hints:), (IMP)hookBestRep);
   origAdjustDarkText = swapInstanceMethod(objc_getClass("CLgNotesTextView"), NSSelectorFromString(@"adjustDarkText"), (IMP)hookAdjustDarkText);
   notesTextView = objc_getClass("CLgNotesTextView");
   origSetCaretColor = swapInstanceMethod([NSTextView class], @selector(setInsertionPointColor:), (IMP)hookSetCaretColor);
   origSetTypingAttributes = swapInstanceMethod([NSTextView class], @selector(setTypingAttributes:), (IMP)hookSetTypingAttributes);
   origFieldBackground = swapInstanceMethod([NSTextField class], @selector(setBackgroundColor:), (IMP)hookFieldBackground);
   origCellBackground = swapInstanceMethod(objc_getClass("MATextFieldCell"), NSSelectorFromString(@"setNSBackgroundColor:"), (IMP)hookCellBackground);
   origNibDecode = swapInstanceMethod(objc_getClass("UINibDecoder"), @selector(decodeObjectForKey:), (IMP)hookNibDecode);
   origAppearanceDecode = swapInstanceMethod([NSAppearance class], @selector(initWithCoder:), (IMP)hookAppearanceDecode);
   origHeaderDraw = swapInstanceMethod([NSTableHeaderView class], @selector(drawRect:), (IMP)hookHeaderDraw);
   toolbarOnColor = class_getInstanceVariable(objc_getClass("_TtC5Logic17ToolbarButtonCell"), "onColor");
   origToolbarImage = swapInstanceMethod(objc_getClass("_TtC5Logic17ToolbarButtonCell"), @selector(drawImage:withFrame:inView:), (IMP)hookToolbarImage);
   origButtonImage = swapInstanceMethod([NSButtonCell class], @selector(drawImage:withFrame:inView:), (IMP)hookButtonImage);
   if (paintStrength > 0) {
      Dl_info info;

      if (regionDrawStart && dladdr((const void *)regionDrawStart, &info)) {
         loadSymbols(info.dli_fbase);
      }
      trace("symbols %zu look %d", symbolCount, paintLook);
      loadHandFont();
      readSwitches();
      objc_setExceptionPreprocessor(noteException);
      // Logic derives other fonts from the system font, so requests for it get the true one.
      origFontDesign = swapInstanceMethod([NSFont systemFontOfSize:12].fontDescriptor.class, @selector(fontDescriptorWithDesign:), (IMP)hookFontDesign);
      watchWindows();
   }
   if (surfaceMax < 1 || isTinted) {
      origOrderWindow = swapInstanceMethod([NSWindow class], @selector(orderWindow:relativeTo:), (IMP)hookOrderWindow);
      scaledControlBackground = [NSColor colorWithSRGBRed:surfaceMax * tint[0] green:surfaceMax * tint[1] blue:surfaceMax * tint[2] alpha:1];
      origClipBackground = swapInstanceMethod([NSClipView class], @selector(backgroundColor), (IMP)hookClipBackground);
      if (objc_getClass("NSToolbarPlatterView")) {
         origPlatterLayout = swapInstanceMethod(objc_getClass("NSToolbarPlatterView"), @selector(layout), (IMP)hookPlatterLayout);
      }
   }
   tooltip = objc_getClass("CTooltipView");
   origTooltipLabel = swapInstanceMethod(tooltip, NSSelectorFromString(@"labelAttributes"), (IMP)hookTooltipLabel);
   origTooltipValue = swapInstanceMethod(tooltip, NSSelectorFromString(@"valueAttributes"), (IMP)hookTooltipValue);
   origTooltipRightValue = swapInstanceMethod(tooltip, NSSelectorFromString(@"rightAlignedValueAttributes"), (IMP)hookTooltipRightValue);
   reportStart();
   if (getenv("LP_OUT")) {
      outDir = [NSString stringWithUTF8String:getenv("LP_OUT")];
      renderTest();
   }
}
