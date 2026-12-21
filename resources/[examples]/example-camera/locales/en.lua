-- The camera example's own texts: the roll line and the photo mode lines, as the
-- game words them, and the filters /camera filter takes. {taken} and {capacity}
-- are photo counts, {filter} a filter's name and {percent} its intensity

return {
    roll = "{taken} / {capacity}",
    filter = "Filter: {filter}",
    intensity = "Intensity: {percent}%",
    filters = {
        daguerreotype = "Daguerreotype",
        tintype = "Tintype",
        cyanotype = "Cyanotype",
        platinum = "Platinum Print",
        noir = "Noir",
        western = "Western",
    },
}
