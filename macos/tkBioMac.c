/*
 * tkBioMac.c --
 *
 *	Platform layer of the biotext widget for TkAqua (macOS, Cocoa,
 *	no X11).
 *
 *	Rewritten on 2026-11-20 (the previous file, a 2000s ATSUI-era
 *	draft that referenced fields that no longer exist, is kept as
 *	tkBioMac.c.bak_20261120).
 *
 *	Design: no direct CoreGraphics/CoreText call and no private
 *	TkAqua header (tkMacOSXPrivate.h changes a lot between 8.6.11,
 *	8.6.18 and 9.0). Everything goes through what TkAqua exports
 *	through the stubs tables, the same way Tk's own widgets draw:
 *	  - the Xlib emulation (tkIntXlibDecls.h): XCreateGC,
 *	    XSetForeground, XFillRectangle, XFreeGC -- implemented by Tk
 *	    with CoreGraphics in macosx/tkMacOSXDraw.c;
 *	  - Tk_DrawChars, implemented with CoreText in
 *	    macosx/tkMacOSXFont.c.
 *	The drawable is the off-screen Pixmap created by BiotextDisplay()
 *	(tkBiotext.c), copied to the window with XCopyArea; TkAqua takes
 *	care of the "draw only inside -[NSView drawRect:]" rule of
 *	macOS >= 10.14, exactly as for the canvas or text widgets.
 *	Font handling follows win/tkBioWin.c: a Tk_Font built from
 *	FontFamily/FontSize/FontWeight, stored in bioPtr->winFont.
 */

#define NO_PROTOTYPE 1
#include "../generic/tkBiotext.h"

/* Number of characters measured to detect fractional advances. */
#define PROBE_LEN 32

/*
 * Font actually used for drawing and metrics: the one built from
 * FontFamily/FontSize/FontWeight by BiotextSetFont(), or the "-font"
 * option as a fallback if that font could not be built.
 */
static Tk_Font
BiotextGetMacFont(Biotext *bioPtr)
{
    return (bioPtr->winFont != NULL) ? bioPtr->winFont : bioPtr->tkfont;
}

/*
 *--------------------------------------------------------------
 *
 * BiotextFontInfo --
 *	Fill charWidth/charHeight/ascent/descent/lineHeight from the
 *	current font, and decide whether runs of characters can be
 *	drawn with a single Tk_DrawChars call (perCharDraw == 0).
 *
 *	CoreText places glyphs at their real, fractional advance (7.2 px
 *	for Courier 12, for instance), whereas the widget grid uses the
 *	integer charWidth. Drawing a run of 60 residues in one call would
 *	then drift several pixels away from the colored cell backgrounds.
 *	If PROBE_LEN characters do not measure exactly PROBE_LEN times the
 *	width of one, every character is drawn on its own, at its grid
 *	position.
 *
 *--------------------------------------------------------------
 */
void
BiotextFontInfo(register Biotext *bioPtr)
{
    Tk_FontMetrics fm;
    Tk_Font tkfont = BiotextGetMacFont(bioPtr);
    char probe[PROBE_LEN];
    int w1;

    /* Called while the widget record is being built, before
     * Tk_InitOptions() has set "-font": see the same guard in
     * tkBioWin.c. Leave the metrics alone then. */
    if (tkfont == NULL) {
	return;
    }

    Tk_GetFontMetrics(tkfont, &fm);
    w1 = Tk_TextWidth(tkfont, "M", 1);
    if (w1 <= 0) {
	w1 = 1;
    }
    memset(probe, 'M', PROBE_LEN);
    bioPtr->perCharDraw = (Tk_TextWidth(tkfont, probe, PROBE_LEN) != PROBE_LEN * w1);

    bioPtr->charWidth  = w1;
    bioPtr->charHeight = fm.linespace;
    bioPtr->ascent     = fm.ascent;
    bioPtr->descent    = fm.descent;
    bioPtr->lineHeight = fm.linespace;
    return;
}

/*
 *--------------------------------------------------------------
 *
 * BiotextSetFont --
 *	Build the font from FontFamily, FontSize (pixels, as with Xft's
 *	FC_PIXEL_SIZE, hence the negative size given to Tk) and
 *	FontWeight, then update the metrics and the requested geometry.
 *	On failure the previous font is kept (same policy as the Unix
 *	and Windows versions) and the Tk error is left in interp.
 *
 *--------------------------------------------------------------
 */
int
BiotextSetFont(register Biotext *bioPtr)
{
    Tcl_Interp *interp = bioPtr->interp;
    Tcl_Obj *descObj;
    Tk_Font newFont;
    const char *weight;
    int bdi;

    if (bioPtr->tkwin != NULL && bioPtr->FontFamily != NULL) {
	weight = (bioPtr->FontWeight != NULL && strcmp(bioPtr->FontWeight, "bold") == 0) ? "bold" : "normal";

	/* Built as a Tcl list so that family names with spaces
	 * ("Courier New", "Andale Mono") are passed as one element. */
	descObj = Tcl_NewListObj(0, NULL);
	Tcl_IncrRefCount(descObj);
	Tcl_ListObjAppendElement(NULL, descObj, Tcl_NewStringObj(bioPtr->FontFamily, -1));
	Tcl_ListObjAppendElement(NULL, descObj, Tcl_NewIntObj(-bioPtr->FontSize));
	Tcl_ListObjAppendElement(NULL, descObj, Tcl_NewStringObj(weight, -1));
	newFont = Tk_GetFont(interp, bioPtr->tkwin, Tcl_GetString(descObj));
	Tcl_DecrRefCount(descObj);

	if (newFont == NULL) {
	    return TCL_ERROR;
	}
	/* Free the old font only once the new one is loaded. */
	if (bioPtr->winFont != NULL) {
	    Tk_FreeFont(bioPtr->winFont);
	}
	bioPtr->winFont = newFont;
    }

    if (BiotextGetMacFont(bioPtr) == NULL) {
	return TCL_OK;
    }
    BiotextFontInfo(bioPtr);
    bioPtr->font = Tk_FontId(BiotextGetMacFont(bioPtr));

    if (bioPtr->tkwin != NULL) {
	bdi = bioPtr->borderWidth + bioPtr->highlightWidth;
	Tk_GeometryRequest(bioPtr->tkwin,
		bioPtr->charWidth  * bioPtr->widthChar  + 2 * bdi,
		bioPtr->charHeight * bioPtr->heightChar + 2 * bdi);
    }
    return TCL_OK;
}

/*
 * Colors: Tk pixel values (Tag.fg / Tag.bg, XColor.pixel) are used
 * directly with XSetForeground, so nothing has to be converted.
 */
void
Biotext_AssignMappingColors(register Biotext *bioPtr)
{
    return;
}

void
Biotext_AssignTagColors(register Biotext *bioPtr, int k)
{
    return;
}

/*
 *--------------------------------------------------------------
 *
 * DrawCells --
 *	Draw "len" characters of "str" in consecutive grid cells starting
 *	at pixel (x, y) (y = top of the cell): background cells in "bg",
 *	glyphs in "fg". fillBg == 0 skips the background (the mapping
 *	loop fills each cell itself).
 *
 *--------------------------------------------------------------
 */
static void
DrawCells(Biotext *bioPtr, Drawable d, GC gc, Tk_Font tkfont,
	  int fillBg, unsigned long fg, unsigned long bg,
	  const char *str, int len, int x, int y)
{
    Display *display = bioPtr->display;
    int wc = bioPtr->charWidth;
    int i;

    if (len <= 0) {
	return;
    }
    if (fillBg) {
	XSetForeground(display, gc, bg);
	XFillRectangle(display, d, gc, x, y, (unsigned) (wc * len), (unsigned) bioPtr->lineHeight);
    }
    XSetForeground(display, gc, fg);
    if (bioPtr->perCharDraw) {
	for (i = 0; i < len; i++) {
	    Tk_DrawChars(display, d, gc, tkfont, str + i, 1, x + i * wc, y + bioPtr->ascent);
	}
    } else {
	Tk_DrawChars(display, d, gc, tkfont, str, len, x, y + bioPtr->ascent);
    }
}

/*
 *--------------------------------------------------------------
 *
 * BiotextDrawAlignment --
 *	Draw the visible part of the alignment into "d" (the pixmap of
 *	BiotextDisplay). Same structure as unix/tkBioUnix.c: plain
 *	colors, or per-residue mapping colors, then tags on top.
 *
 *--------------------------------------------------------------
 */
void
BiotextDrawAlignment(register Biotext *bioPtr, Drawable d)
{
    Display *display = bioPtr->display;
    Tk_Font tkfont = BiotextGetMacFont(bioPtr);
    GC gc;
    int LinesPerPage, ResPerPage, nVisible;
    int startXC, startYC, finXC, finYC;
    int bdi, wc, hc, xP, yP, i, j, k, k0, lg, xP0;
    unsigned long fg, bg;

    int **MapSeq = bioPtr->MapSeq;
    char **Seq   = bioPtr->SeqMat;
    Tag *Map     = bioPtr->Mapping;
    Tag *Tags    = bioPtr->Tags;

    if (tkfont == NULL || d == None) {
	return;
    }

    bdi = bioPtr->borderWidth + bioPtr->highlightWidth;
    wc  = bioPtr->charWidth;
    hc  = bioPtr->lineHeight;

    LinesPerPage = MIN(bioPtr->nbSeqs, bioPtr->heightChar);
    ResPerPage   = MIN(bioPtr->lgSeqs, bioPtr->widthChar);
    startXC = bioPtr->leftIndex;
    finXC   = MIN(startXC + ResPerPage, bioPtr->lgSeqs);   /* exclusive */
    startYC = bioPtr->topIndex;
    finYC   = MIN(startYC + LinesPerPage, bioPtr->nbSeqs); /* exclusive */
    nVisible = finXC - startXC;
    if (nVisible <= 0 || finYC <= startYC) {
	return;
    }

    /* Private scratch GC: the GCs returned by Tk_GetGC are shared and
     * must not be modified with XSetForeground. */
    gc = XCreateGC(display, d, 0, NULL);
    if (gc == NULL) {
	return;
    }

    /* (2026-12-16) after "clean" the map flag is still on, without any
     * mapping : MapSeq is NULL (SIGSEGV) */
    if (! (bioPtr->flags & MAP_RESIDUES) || MapSeq == NULL || Map == NULL) {
	/*
	 * No mapping: default foreground and background colors.
	 */
	fg = bioPtr->XfgColor ? bioPtr->XfgColor->pixel : Tk_3DBorderColor(bioPtr->fgBorder)->pixel;
	bg = bioPtr->XbgColor ? bioPtr->XbgColor->pixel : Tk_3DBorderColor(bioPtr->bgBorder)->pixel;
	yP = bdi;
	for (i = startYC; i < finYC; i++) {
	    DrawCells(bioPtr, d, gc, tkfont, 1, fg, bg, Seq[i] + startXC, nVisible, bdi, yP);
	    yP += hc;
	}
    } else {
	/*
	 * Mapping: fill every cell with its own background, draw the
	 * glyphs by runs of identical foreground color.
	 */
	yP = bdi;
	for (i = startYC; i < finYC; i++) {
	    xP0 = xP = bdi;
	    lg  = 0;
	    k0  = MapSeq[i][startXC];
	    for (j = startXC; j < finXC; j++) {
		k = MapSeq[i][j];
		XSetForeground(display, gc, Map[k].bg);
		XFillRectangle(display, d, gc, xP, yP, (unsigned) wc, (unsigned) hc);
		if (Map[k].fg != Map[k0].fg) {
		    DrawCells(bioPtr, d, gc, tkfont, 0, Map[k0].fg, 0, Seq[i] + j - lg, lg, xP0, yP);
		    lg  = 0;
		    xP0 = xP;
		    k0  = k;
		}
		lg++;
		xP += wc;
	    }
	    DrawCells(bioPtr, d, gc, tkfont, 0, Map[k0].fg, 0, Seq[i] + finXC - lg, lg, xP0, yP);
	    yP += hc;
	}
    }

    /*
     * Tags on top. Coordinates of a tag: one list per sequence, each
     * holding {c1 c2 c1 c2 ...} column ranges (inclusive). Unlike the
     * Unix version, the visible window is taken as [start, fin[ and
     * the cells are offset by the border (bdi) like the rest of the
     * drawing, so a tag never overflows the last visible column nor
     * reads past the end of a row.
     */
    if ((bioPtr->flags & TAG_ALIGNMENT) && (bioPtr->nbTags > 0)) {
	int iTag, c1, c2, cs, ce;
	Tcl_Size nelt, len;
	Tcl_Obj *tagObj, *valObj, **eltObj;

	for (k = 0; k < bioPtr->nbTags; k++) {
	    if (Tcl_ListObjIndex(NULL, bioPtr->listTags, k, &tagObj) != TCL_OK || tagObj == NULL
		    || Tcl_GetIntFromObj(NULL, tagObj, &iTag) != TCL_OK) {
		continue;
	    }
	    if (Tcl_ListObjGetElements(NULL, Tags[iTag].coords, &nelt, &eltObj) != TCL_OK) {
		continue;
	    }
	    for (i = startYC; i < finYC && i < nelt; i++) {
		if (Tcl_ListObjLength(NULL, eltObj[i], &len) != TCL_OK || len <= 0) {
		    continue;
		}
		yP = bdi + (i - startYC) * hc;
		for (j = 0; j + 1 < len; j += 2) {
		    Tcl_ListObjIndex(NULL, eltObj[i], j, &valObj);
		    if (Tcl_GetIntFromObj(NULL, valObj, &c1) != TCL_OK) continue;
		    Tcl_ListObjIndex(NULL, eltObj[i], j + 1, &valObj);
		    if (Tcl_GetIntFromObj(NULL, valObj, &c2) != TCL_OK) continue;
		    cs = MAX(startXC, c1);
		    ce = MIN(finXC - 1, c2);
		    if (cs > ce) {
			continue;
		    }
		    DrawCells(bioPtr, d, gc, tkfont, 1, Tags[iTag].fg, Tags[iTag].bg,
			      Seq[i] + cs, ce - cs + 1, bdi + (cs - startXC) * wc, yP);
		}
	    }
	}
    }

    XFreeGC(display, gc);
    return;
}
