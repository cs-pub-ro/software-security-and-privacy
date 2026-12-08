# Regenerate PNG diagrams from their SVG sources.
# pdflatex includes the PNGs; the SVGs are the editable source.
# (The other PNG/JPG assets here are downloaded, with no SVG source.)

SVGS = $(wildcard *.svg)
PNGS = $(SVGS:.svg=.png)

# Rendering density (dpi). Higher = sharper slides, bigger files.
DENSITY = 144

all: $(PNGS)

%.png: %.svg
	convert -background white -density $(DENSITY) $< $@

clean:
	rm -f $(PNGS)

.PHONY: all clean
