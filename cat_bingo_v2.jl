using Random

# Helper function to wrap text for SVG using tspan
function wrap_text_svg(str, max_chars_per_line=12)
    words = split(str, " ")
    lines = String[]
    current_line = ""
    
    for word in words
        if length(current_line) + length(word) > max_chars_per_line
            push!(lines, strip(current_line))
            current_line = word * " "
        else
            current_line *= word * " "
        end
    end
    push!(lines, strip(current_line))
    return lines
end

function generate_bingo_card_svg(n::Int, cat_elements::Vector{String}, free_elements::Vector{String};
                                 num_cards::Int=1, 
                                 base_filename::String="cat_bingo_v2",
                                 box_size::Int=120,
                                 gap::Int=15,
                                 margin::Int=20,
                                 box_bg_color::String="white",
                                 box_outline_color::String="black",
                                 text_color::String="black",
                                 font_size::Int=14)
    
    # Calculate free space position (1-indexed)
    # Odd n: center (3,3 for 5x5)
    # Even n: upper-left center (2,2 for 4x4, 3,3 for 6x6)
    free_pos = Int(ceil(n / 2))
    
    # Total image dimensions
    img_size = 2 * margin + n * box_size + (n - 1) * gap
    
    for k in 1:num_cards
        # Select n*n - 1 random cat elements
        if length(cat_elements) < (n * n - 1)
            error("Not enough cat elements. Need at least $(n*n-1).")
        end
        selected_cats = shuffle(cat_elements)[1:(n*n-1)]
        
        # Select 1 random free space element
        free_text = rand(free_elements)
        
        # Prepare the grid data
        grid = Vector{String}(undef, n * n)
        cat_idx = 1
        for i in 1:n
            for j in 1:n
                flat_idx = (i - 1) * n + j
                if i == free_pos && j == free_pos
                    grid[flat_idx] = free_text
                else
                    grid[flat_idx] = selected_cats[cat_idx]
                    cat_idx += 1
                end
            end
        end
        
        # Start SVG string
        svg = """<svg width="$img_size" height="$img_size" viewBox="0 0 $img_size $img_size" xmlns="http://www.w3.org/2000/svg">
    <!-- Transparent background (default) -->
"""
        
        for i in 1:n
            for j in 1:n
                x = margin + (j - 1) * (box_size + gap)
                y = margin + (i - 1) * (box_size + gap)
                
                # Draw box
                svg *= "    <rect x=\"$x\" y=\"$y\" width=\"$box_size\" height=\"$box_size\" fill=\"$box_bg_color\" stroke=\"$box_outline_color\" stroke-width=\"2\" rx=\"5\" />\n"
                
                # Draw text
                flat_idx = (i - 1) * n + j
                text_lines = wrap_text_svg(grid[flat_idx])
                
                # Calculate vertical start to center the text block
                line_height = font_size * 1.2
                total_text_height = length(text_lines) * line_height
                start_y = y + (box_size - total_text_height) / 2 + font_size * 0.8 # adjustment for baseline
                
                center_x = x + box_size / 2
                
                for (idx, line) in enumerate(text_lines)
                    line_y = start_y + (idx - 1) * line_height
                    svg *= "    <text x=\"$center_x\" y=\"$line_y\" font-family=\"sans-serif\" font-size=\"$(font_size)px\" text-anchor=\"middle\" fill=\"$text_color\">$line</text>\n"
                end
            end
        end
        
        svg *= "</svg>"
        
        # Save file
        mkpath("bingo_cards")
        filename = "bingo_cards/$(base_filename)_$(k).svg"
        open(filename, "w") do io
            write(io, svg)
        end
        println("Generated: $filename")
    end
end

# --- Configuration ---

cat_elements = [
    "Cow Cat", "Black Cat", "Tabby Cat", "FAT Cat", "Orange Cat",
    "Fluffy Cat", "Tuxi Cat", "White Cat", "Calico Cat", "Torti Cat",
    "Kitten", "Old Man Cat", "Window Cat", "Boots With the Fur Cat", "Grey Cat",
    "Sleeping Cat", "Friendly Cat", "Chatty Cat", "Apricot Cat", "Scaredy Cat",
    "Necklace Cat", "Siamese Cat", "Cat Cutout", "Stubby Tail or Ears", "Mustache Cat",
    "Scrawny Cat", "Smarty Cat", "Pink nose or Toes", "Black Nose or Toes", "Princess Cat",
    "Lazy Cat", "Sentry Cat"
]

free_space_elements = [
     "CAT!", "CHRIS LOVES EMILY", "COOL ROCK", "CAT LOVER"
]

# Generate 6 cards of 5x5
generate_bingo_card_svg(5, cat_elements, free_space_elements, num_cards=6, base_filename="cat_bingo_v2_5x5")

# Generate 6 cards of 4x4 to test even logic
generate_bingo_card_svg(4, cat_elements, free_space_elements, num_cards=5, base_filename="cat_bingo_v2_4x4")
