using Cairo

# --- Configuration ---
# This script compiles individual bingo cards into a single PDF, 
# placing two cards per page on a Landscape-oriented Letter sheet.
# Letter Landscape: 792 points wide by 612 points high.

const COMP_CONFIG = (
    input_dir = "bingo_cards_final",
    output_file = "bingo_set_compiled.pdf",
    
    # Page settings (Letter Landscape)
    page_width = 792.0,
    page_height = 612.0,
    
    # Scaling to fit two cards on one page
    # Each card is 612x792 (Portrait). 
    # To fit two side-by-side, we rotate them or scale them.
    # User wants two per page if page is landscape. 
    # Side-by-side on 792 width means each has ~396 width.
    # 396/612 = 0.647 scaling.
    card_scale = 0.62,
    
    # Positions for the two cards (centers)
    left_x = 198.0,
    right_x = 594.0,
    y_center = 306.0,
    
    # Pattern for files to include
    file_pattern = r"_final\.pdf$"
)

"""
    compile_bingo_cards()
Main function to read individual PDFs, convert to temporary PNGs, 
and arrange them on a new PDF.
"""
function compile_bingo_cards()
    # 1. Get files
    if !isdir(COMP_CONFIG.input_dir)
        error("Input directory not found: $(COMP_CONFIG.input_dir)")
    end
    
    files = filter(f -> occursin(COMP_CONFIG.file_pattern, f), readdir(COMP_CONFIG.input_dir))
    sort!(files) # Ensure consistent order
    
    if isempty(files)
        println("No final bingo cards found in $(COMP_CONFIG.input_dir)")
        return
    end
    
    println("Compiling $(length(files)) cards into $(COMP_CONFIG.output_file)...")

    # 2. Create the master PDF surface
    master_surf = CairoPDFSurface(COMP_CONFIG.output_file, COMP_CONFIG.page_width, COMP_CONFIG.page_height)
    cr = CairoContext(master_surf)

    # Process in pairs
    for i in 1:2:length(files)
        println("Page $((i+1)÷2): Processing batch starting with $(files[i])")
        
        # Batch of up to 2 files
        batch = files[i:min(i+1, end)]
        
        for (idx, filename) in enumerate(batch)
            input_path = joinpath(COMP_CONFIG.input_dir, filename)
            temp_png = "temp_compile_$(idx).png"
            
            # Convert PDF card to PNG for Cairo to read
            run(`gs -dNOPAUSE -dBATCH -sDEVICE=png16m -r150 -sOutputFile=$temp_png $input_path`)
            
            card_surf = read_from_png(temp_png)
            cw = width(card_surf)
            ch = height(card_surf)
            
            # Draw on master PDF
            save(cr)
            
            target_x = (idx == 1) ? COMP_CONFIG.left_x : COMP_CONFIG.right_x
            translate(cr, target_x, COMP_CONFIG.y_center)
            
            # Calculate scale based on the high-res PNG (r150)
            # 72/150 = 0.48 multiplier to get back to points, then user scale
            s = COMP_CONFIG.card_scale * (72.0 / 150.0)
            scale(cr, s, s)
            
            set_source_surface(cr, card_surf, -cw/2, -ch/2)
            paint(cr)
            
            restore(cr)
            
            # Cleanup
            rm(temp_png)
        end
        
        # Finish page
        show_page(cr)
    end

    finish(master_surf)
    destroy(cr)
    println("\nSuccess! Final compiled PDF is: $(COMP_CONFIG.output_file)")
end

compile_bingo_cards()
