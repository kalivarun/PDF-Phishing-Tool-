#!/bin/bash

# PDF Link Overlay Generator
# Takes any PDF and adds invisible Grabify links to every page

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════════════╗"
echo "║        PDF LINK OVERLAY GENERATOR                        ║"
echo "║     Adds invisible tracking links to any PDF             ║"
echo "║                                       ~By Varun Chandra  ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Install required tools
echo -e "${YELLOW}[*] Checking required tools...${NC}"
sudo apt update
sudo apt install -y python3-pip python3-pil python3-reportlab ghostscript qpdf

# Install Python packages
pip install PyPDF2 reportlab pillow --break-system-packages 2>/dev/null || pip install PyPDF2 reportlab pillow

# Get input PDF
echo -e "${BLUE}"
read -p "[?] Enter path to original PDF file: " INPUT_PDF
if [ ! -f "$INPUT_PDF" ]; then
    echo -e "${RED}[-] File not found: $INPUT_PDF${NC}"
    exit 1
fi
echo -e "${NC}"

# Get Grabify link
echo -e "${BLUE}"
read -p "[?] Enter your Grabify tracking link: " GRABIFY_LINK
echo -e "${NC}"

# Get output filename
echo -e "${BLUE}"
read -p "[?] Enter output PDF filename [output_with_link.pdf]: " OUTPUT_PDF
OUTPUT_PDF=${OUTPUT_PDF:-output_with_link.pdf}
if [[ ! "$OUTPUT_PDF" =~ \.pdf$ ]]; then
    OUTPUT_PDF="${OUTPUT_PDF}.pdf"
fi
echo -e "${NC}"

# Create Python script
cat > pdf_overlay.py << 'EOF'
#!/usr/bin/env python3
import sys
import os
from PyPDF2 import PdfReader, PdfWriter, PdfFileReader, PdfFileWriter
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import letter, A4
import io

def get_page_size(pdf_reader, page_num):
    """Get the dimensions of a PDF page"""
    page = pdf_reader.pages[page_num]
    media_box = page.mediabox

    # Get dimensions
    width = float(media_box.width)
    height = float(media_box.height)

    return width, height

def add_invisible_link_layer(input_pdf, output_pdf, target_url):
    """Add invisible link covering entire page to every page of PDF"""

    print(f"[*] Reading PDF: {input_pdf}")

    # Open the source PDF
    with open(input_pdf, 'rb') as f:
        source_pdf = PdfReader(f)
        output = PdfWriter()

        total_pages = len(source_pdf.pages)
        print(f"[*] Total pages: {total_pages}")

        # Process each page
        for page_num in range(total_pages):
            print(f"[*] Processing page {page_num + 1}/{total_pages}...")

            # Get page dimensions
            width, height = get_page_size(source_pdf, page_num)
            print(f"    Page size: {width} x {height} points")

            # Create an overlay PDF with the link
            packet = io.BytesIO()
            c = canvas.Canvas(packet, pagesize=(width, height))

            # Create invisible link covering entire page
            # Using a transparent rectangle with link
            c.setFillColorRGB(1, 1, 1, alpha=0)  # Completely transparent
            c.rect(0, 0, width, height, fill=1, stroke=0)
            c.linkURL(target_url, (0, 0, width, height), relative=1)

            # Add a very small white text at the corner (completely invisible)
            c.setFillColorRGB(1, 1, 1)  # White text
            c.setFont("Helvetica", 1)
            c.drawString(width-2, 2, ".")

            c.save()

            # Move to beginning of buffer
            packet.seek(0)

            # Read the overlay PDF
            overlay_pdf = PdfReader(packet)

            # Get the source page
            source_page = source_pdf.pages[page_num]

            # Merge the overlay with the source page
            if len(overlay_pdf.pages) > 0:
                source_page.merge_page(overlay_pdf.pages[0])

            # Add the modified page to output
            output.add_page(source_page)

        # Write the output PDF
        print(f"[*] Writing output PDF: {output_pdf}")
        with open(output_pdf, 'wb') as f:
            output.write(f)

        print(f"[+] Successfully created: {output_pdf}")
        return True

if __name__ == "__main__":
    if len(sys.argv) < 4:
        print("Usage: python3 pdf_overlay.py <input.pdf> <output.pdf> <grabify_link>")
        sys.exit(1)

    input_file = sys.argv[1]
    output_file = sys.argv[2]
    grabify_link = sys.argv[3]

    success = add_invisible_link_layer(input_file, output_file, grabify_link)

    if success:
        print("\n[✓] PDF with invisible links created successfully!")
        print(f"    • Original content preserved")
        print(f"    • Every page has invisible link")
        print(f"    • Click ANYWHERE to trigger: {grabify_link}")
    else:
        print("\n[✗] Failed to create PDF")
EOF

# Run the Python script
echo -e "${YELLOW}[*] Adding invisible links to your PDF...${NC}"
python3 pdf_overlay.py "$INPUT_PDF" "$OUTPUT_PDF" "$GRABIFY_LINK"

if [ $? -eq 0 ] && [ -f "$OUTPUT_PDF" ]; then
    echo -e "${GREEN}"
    echo "╔══════════════════════════════════════════════════════════╗"
    echo "║                     SUCCESS!                             ║"
    echo "╚══════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo -e "${GREEN}[✓] Input PDF: ${NC}$INPUT_PDF"
    echo -e "${GREEN}[✓] Output PDF: ${NC}$OUTPUT_PDF"
    echo -e "${GREEN}[✓] File size: ${NC}$(du -h "$OUTPUT_PDF" | cut -f1)"
    echo -e "${GREEN}[✓] Tracking link: ${NC}$GRABIFY_LINK"
    echo ""
    echo -e "${YELLOW}[!] How it works:${NC}"
    echo "    • Original PDF content is UNCHANGED"
    echo "    • An INVISIBLE link covers EVERY page"
    echo "    • Click ANYWHERE on ANY page to trigger the link"
    echo "    • Looks 100% identical to original PDF"
    echo ""
    echo -e "${BLUE}To test:${NC}"
    echo "    xdg-open \"$OUTPUT_PDF\""
    echo ""

    # Optional: Show first few pages info
    echo -e "${YELLOW}[*] Output file details:${NC}"
    pdfinfo "$OUTPUT_PDF" 2>/dev/null | head -5 || echo "    PDF is valid"
else
    echo -e "${RED}[-] Failed to create PDF${NC}"
    exit 1
fi
