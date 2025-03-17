RDL := soc_top.rdl
OUT := out
VENV := .venv
PEAKRDL := $(VENV)/bin/peakrdl
PANDOC ?= pandoc
PORT ?= 8000

.PHONY: all html pdf md clean deps serve

all: html

deps:
	python3 -m venv $(VENV)
	$(VENV)/bin/pip install --upgrade pip
	$(VENV)/bin/pip install peakrdl-html peakrdl-markdown systemrdl-compiler

html: deps
	rm -rf $(OUT)/html
	mkdir -p $(OUT)/html
	$(PEAKRDL) html $(RDL) -o $(OUT)/html

md: deps
	mkdir -p $(OUT)
	$(PEAKRDL) markdown $(RDL) -o $(OUT)/soc_top.md

pdf: md
	mkdir -p $(OUT)
	$(PANDOC) $(OUT)/soc_top.md -o $(OUT)/soc_top.pdf \
		--pdf-engine=xelatex \
		--variable=documentclass:article \
		--variable=geometry:margin=1in \
		--toc

serve: html
	python3 -m http.server $(PORT) -d $(OUT)/html

clean:
	rm -rf $(OUT) $(VENV)
