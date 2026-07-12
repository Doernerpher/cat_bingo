using Cairo

# --- Configuration ---
# You can adjust these values to change the placement and size of the bingo cards
# Coordinates are in points (1 point = 1/72 inch)
# The background is Letter size: 612 wide by 792 high.

const CONFIG = (
    background_pdf = "bingo_background.pdf",
    temp_background_png = "temp_bingo_background.png",
    input_dir = "bingo_cards",
    output_dir = "bingo_cards_final",
    
    # Placement settings
    scale = 0.8,        # 1.0 is original size.
    x_offset = 306.0,   # X-coordinate of the center (306 is middle of 612)
    y_offset = 480.0,   # Y-coordinate of the center orig 430
    
    # Pattern to match version 2 outputs
    file_pattern = r"cat_bingo_v2_.*\.(svg|png)"
)

"""
    convert_pdf_to_png(pdf_path, png_path)
Uses Ghostscript to convert the first page of a PDF to a PNG at 72 DPI.
"""
function convert_pdf_to_png(pdf_path, png_path)
    if !isfile(pdf_path)
        error("Background PDF not found at: $pdf_path")
    end
    println("Converting $pdf_path to $png_path...")
    cmd = `gs -dNOPAUSE -dBATCH -sDEVICE=png16m -r72 -sOutputFile=$png_path $pdf_path`
    run(cmd)
end

"""
    process_bingo_cards()
Main function to loop through bingo cards and overlay them on the background using Cairo.
"""
function process_bingo_cards()
    # 1. Ensure output directory exists
    if !isdir(CONFIG.output_dir)
        mkpath(CONFIG.output_dir)
        println("Created directory: $(CONFIG.output_dir)")
    end

    # 2. Convert PDF background to PNG
    convert_pdf_to_png(CONFIG.background_pdf, CONFIG.temp_background_png)
    
    # 3. Load background to get dimensions
    bg_surf = read_from_png(CONFIG.temp_background_png)
    bg_w = width(bg_surf)
    bg_h = height(bg_surf)
    println("Background dimensions: $bg_w x $bg_h")

    # 4. Get list of bingo card files
    files = readdir(CONFIG.input_dir)
    matching_files = filter(f -> occursin(CONFIG.file_pattern, f), files)
    
    if isempty(matching_files)
        println("No files found matching the pattern: $(CONFIG.file_pattern)")
        return
    end
    
    println("Found $(length(matching_files)) cards to process.")

    for filename in matching_files
        input_path = joinpath(CONFIG.input_dir, filename)
        base_name = splitext(filename)[1]
        output_path = joinpath(CONFIG.output_dir, base_name * "_final.pdf")
        
        println("Processing $filename -> $output_path")
        
        # Convert SVG to PNG if needed
        current_card_png = ""
        if endswith(filename, ".svg")
            current_card_png = "temp_card.png"
            run(`rsvg-convert -f png -o $current_card_png $input_path`)
        else
            current_card_png = input_path
        end

        # Load card surface
        card_surf = read_from_png(current_card_png)
        card_w = width(card_surf)
        card_h = height(card_surf)

        # Create output PDF surface
        out_surf = CairoPDFSurface(output_path, bg_w, bg_h)
        cr = CairoContext(out_surf)

        # 1. Draw background
        set_source_surface(cr, bg_surf, 0, 0)
        paint(cr)

        # 2. Draw bingo card on top
        save(cr) # Push state
        
        # Move to the desired offset
        translate(cr, CONFIG.x_offset, CONFIG.y_offset)
        # Apply scaling
        scale(cr, CONFIG.scale, CONFIG.scale)
        # Center the card at the current origin
        set_source_surface(cr, card_surf, -card_w/2, -card_h/2)
        paint(cr)
        
        restore(cr) # Pop state

        # Finalize
        finish(out_surf)
        destroy(cr) # Good practice

        # Cleanup temporary card PNG
        if current_card_png == "temp_card.png"
            rm(current_card_png)
        end
    end
    
    # 5. Cleanup temporary background
    rm(CONFIG.temp_background_png)
    println("\nDone! Final cards are in $(CONFIG.output_dir)")
end

# Run the process
process_bingo_cards()
