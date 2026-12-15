function _treeplot(tree::Tree)
  # Count each subtree once. An isolated node is never queued as a root.
  widths = Dict{Int64, Int}()
  sizehint!(widths, length(tree.nodes))
  for node in postorder(tree)
    width = 0
    for edge in tree.nodes[node].out
      width += widths[tree.branches[edge].target]
    end
    widths[node] = max(width, 1)
  end

  # Carry each parent's horizontal position and leaf offset down the tree
  # instead of finding parents and summing paths separately for every node.
  queue = Tuple{Int64, Int, Float64}[]
  total = 0
  for root in findroots(tree)
    push!(queue, (root, total, 0.0))
    total += widths[root]
  end

  tree_x = Vector{Float64}[]
  tree_y = Vector{Float64}[]
  leaf_indices = Int64[]
  node_ids = Int64[]
  sizehint!(tree_x, length(tree.branches))
  sizehint!(tree_y, length(tree.branches))
  sizehint!(leaf_indices, total)
  sizehint!(node_ids, length(tree.branches))

  front = 1
  while front <= length(queue)
    node, offset, depth = queue[front]
    front += 1
    x = tree.height + depth
    y = (offset + 0.5 * widths[node]) / total
    isinf(x) && error("Inf heights are not supported in plotting")
    @debug "Positioning children" node x y
    for edge in tree.nodes[node].out
      branch = tree.branches[edge]
      child = branch.target
      child_depth = depth + branch.length
      child_x = tree.height + child_depth
      child_y = (offset + 0.5 * widths[child]) / total
      isinf(child_x) && error("Inf heights are not supported in plotting")
      push!(tree_x, [child_x, x, x])
      push!(tree_y, [child_y, child_y, y])
      push!(node_ids, child)
      if isempty(tree.nodes[child].out)
        push!(leaf_indices, length(node_ids))
      else
        push!(queue, (child, offset, child_depth))
      end
      offset += widths[child]
    end
  end
  return tree_x, tree_y, leaf_indices, node_ids
end

@recipe function plot(tree::Tree; plot_leaves = true, hover_ids = false)
  tree_x, tree_y, leaf_indices, node_ids = _treeplot(tree)
  yaxis := false
  grid := :x
  legend := false
  @series begin
    seriestype := :path
    linecolor --> :black
    tree_x, tree_y
  end
  if plot_leaves
    @series begin
      seriestype := :scatter
      marker --> :diamond
      markersize --> min(3, 100 * length(leaf_indices)^-1)
      if hover_ids
        hover := ["Node $x" for x in node_ids[leaf_indices]]
      end
      getindex.(tree_x[leaf_indices], 1),  getindex.(tree_y[leaf_indices], 1)
    end
  end
end
