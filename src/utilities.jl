"""
indegree(tree::Tree,
         node::Int64)

Determine the in degree of a `Node`
"""
function indegree(tree::Tree,
                  node::Int64)
  if !haskey(tree.nodes, node)
    error("Node does not exist")
  end
  return length(tree.nodes[node].in)
end


"""
outdegree(tree::Tree,
          node::Int64)

Determine the out degree of a `Node`
"""
function outdegree(tree::Tree,
                   node::Int64)
  if !haskey(tree.nodes, node)
    error("Node does not exist")
  end
  return length(tree.nodes[node].out)
end


"""
isroot(tree::Tree,
       node::Int64)

Determine if a `Node` is a root `Node`
"""
function isroot(tree::Tree,
                node::Int64)
  if outdegree(tree, node) > 0 && indegree(tree, node) == 0
    return true
  else
    return false
  end
end


"""
isleaf(tree::Tree,
       node::Int64)

Determine if a `Node` is a leaf `Node`
"""
function isleaf(tree::Tree,
                node::Int64)
  if outdegree(tree, node) == 0 && indegree(tree, node) == 1
    return true
  else
    return false
  end
end


"""
isinternal(tree::Tree,
           node::Int64)

Determine if a `Node` is an internal `Node`
"""
function isinternal(tree::Tree,
                    node::Int64)
  if outdegree(tree, node) > 0 && indegree(tree, node) == 1
    return true
  else
    return false
  end
end


"""
nodetype(tree::Tree,
         node::Int64)

Determine if a `Node` is an internal, root, or leaf `Node`
"""
function nodetype(tree::Tree,
                  node::Int64)
  ins = indegree(tree, node)
  outs = outdegree(tree, node)
  if ins == 0
    if outs == 0
      return "Unattached"
    else
      return "Root"
    end
  elseif ins == 1
    if outs == 0
      return "Leaf"
    elseif outs > 0
      return "Internal"
    else
      error("Unknown node type")
    end
  else
    error("Unknown node type")
  end
end


"""
findroots(tree::Tree)

Find the root `Node`s of a `Tree`
"""
function findroots(tree::Tree)
  roots = Int64[]
  for i in keys(tree.nodes)
    if isroot(tree, i)
      push!(roots, i)
    end
  end
  if isempty(roots) && !isempty(tree.branches)
    @warn "No roots detected"
  end
  return roots
end


"""
findleaves(tree::Tree)

Find the leaf `Node`s of a `Tree`. A tree with no branches has no leaves.
"""
function findleaves(tree::Tree)
  leaves = Int64[]
  for i in keys(tree.nodes)
    if isleaf(tree, i)
      push!(leaves, i)
    end
  end
  if isempty(leaves) && !isempty(tree.branches)
    @warn "No leaves detected"
  end
  return leaves
end


"""
findinternals(tree::Tree)

Find the internal `Node`s of a `Tree`
"""
function findinternals(tree::Tree)
  nodes = Int64[]
  for i in keys(tree.nodes)
    if isinternal(tree, i)
      push!(nodes, i)
    end
  end
  # A root connected directly to leaves has no internal nodes.
  return nodes
end


"""
findnonroots(tree::Tree)

Find the non-root `Node`s of a `Tree`
"""
function findnonroots(tree::Tree)
  nonroots = Int64[]
  for i in keys(tree.nodes)
    if !isroot(tree, i)
      push!(nonroots, i)
    end
  end
  if isempty(nonroots) && !isempty(tree.branches)
    @warn "No non-roots detected"
  end
  return nonroots
end


"""
findnonleaves(tree::Tree)

Find the non-leaf `Node`s of a `Tree`
"""
function findnonleaves(tree::Tree)
  nonleaves = Int64[]
  for i in keys(tree.nodes)
    if !isleaf(tree, i)
      push!(nonleaves, i)
    end
  end
  if isempty(nonleaves) && !isempty(tree.branches)
    @warn "No non-leaves detected"
  end
  return nonleaves
end


"""
findexternals(tree::Tree)

Find the external `Node`s of a `Tree`
"""
function findexternals(tree::Tree)
  externals = Int64[]
  for i in keys(tree.nodes)
    if !isinternal(tree, i)
      push!(externals, i)
    end
  end
  if isempty(externals) && !isempty(tree.branches)
    @warn "No external nodes detected"
  end
  return externals
end


"""
parentnode(tree::Tree,
           node::Int64)

Find parent `Node`
"""
function parentnode(tree::Tree,
                    node::Int64)
  if indegree(tree, node) == 1
    return tree.branches[tree.nodes[node].in[1]].source
  else
    error("In degree of specified node != 1")
  end
end


"""
childnodes(tree::Tree,
           node::Int64)

Find child `Node`s
"""
function childnodes(tree::Tree,
                    node::Int64)
  if !haskey(tree.nodes, node)
    error("Node does not exist")
  end
  return Int64[tree.branches[i].target for i in tree.nodes[node].out]
end


"""
descendantnodes(tree::Tree,
                node::Int64)

Find descendant `Node`s
"""
function descendantnodes(tree::Tree,
                         node::Int64)
  # The result doubles as a breadth-first queue, avoiding a temporary
  # vector for every node and a copy of every level.
  nodes = childnodes(tree, node)
  next = 1
  while next <= length(nodes)
    length(nodes) < length(tree.nodes) || throw(ArgumentError("Tree contains a directed cycle"))
    for edge in tree.nodes[nodes[next]].out
      push!(nodes, tree.branches[edge].target)
    end
    next += 1
  end
  return nodes
end


"""
leafnodes(tree::Tree,
          node::Int64)

Find descendant `Node`s which are leaves
"""
function leafnodes(tree::Tree,
                   node::Int64)
  return filter!(id -> isleaf(tree, id), descendantnodes(tree, node))
end


"""
leafcount(tree::Tree,
          node::Int64)

Count the descendant `Node`s which are leaves
"""
function leafcount(tree::Tree,
                   node::Int64)
  return count(id -> isleaf(tree, id), descendantnodes(tree, node))
end


"""
descendantcount(tree::Tree,
                node::Int64)

Find the number of descendant `Nodes`
"""
function descendantcount(tree::Tree,
                         node::Int64)
  return length(descendantnodes(tree, node))
end


# In a forest every node has a unique path to its root. Only materialize the
# path when the caller asks for IDs. A valid path visits at most n nodes.
function _to_root(tree::Tree, node::Int64, path=nothing, nodes=true)
  depth = 0
  total = 0.0
  while true
    current = get(tree.nodes, node, nothing)
    current === nothing && error("Node does not exist")
    depth < length(tree.nodes) || throw(ArgumentError("Tree contains a directed cycle"))
    if path !== nothing && nodes
      push!(path, node)
    end
    isempty(current.in) && return (root=node, depth=depth, distance=total)
    length(current.in) == 1 || throw(ArgumentError("Nodes must have at most one parent"))
    edge = current.in[1]
    if path !== nothing && !nodes
      push!(path, edge)
    end
    branch = tree.branches[edge]
    total += branch.length
    node = branch.source
    depth += 1
  end
end

"""
nodepath(tree::Tree,
         node::Int64)

`Node` pathway through which a specified `Node` connects to a root
"""
function nodepath(tree::Tree,
                  node::Int64)
  path = Int64[]
  _to_root(tree, node, path)
  return path
end


"""
ancestornodes(tree::Tree,
              node::Int64)

Find ancestral `Node`s
"""
function ancestornodes(tree::Tree,
                       node::Int64)
  return nodepath(tree, node)[2:end]
end


"""
ancestorcount(tree::Tree,
              node::Int64)

Number of ancestral `Node`s
"""
function ancestorcount(tree::Tree,
                       node::Int64)
  return _to_root(tree, node).depth
end


"""
noderoot(tree::Tree,
         node::Int64)

The root associated with a specified `Node`
"""
function noderoot(tree::Tree,
                  node::Int64)
  return _to_root(tree, node).root
end


"""
areconnected(tree::Tree,
             node1::Int64,
             node2::Int64)

Check for connectedness of two `Node`s
"""
function areconnected(tree::Tree,
                      node1::Int64,
                      node2::Int64)
  return noderoot(tree, node1) == noderoot(tree, node2)
end


# Strip the shared suffix of the two paths to the root. Keep the common
# ancestor once for node paths and omit all shared edges for branch paths.
function _path_between(tree::Tree, node1::Int64, node2::Int64, nodes::Bool)
  left, right = Int64[], Int64[]
  root1 = _to_root(tree, node1, left, nodes).root
  root2 = _to_root(tree, node2, right, nodes).root
  root1 == root2 || error("Nodes are not connected")
  i, j = length(left), length(right)
  while i > 0 && j > 0 && left[i] == right[j]
    i -= 1
    j -= 1
  end
  resize!(left, nodes ? i+1 : i)
  sizehint!(left, length(left) + j)
  for k in j:-1:1
    push!(left, right[k])
  end
  return left
end

"""
nodepath(tree::Tree,
         node1::Int64,
         node2::Int64)

`Node` pathway through which two specified `Node`s connect
"""
function nodepath(tree::Tree,
                  node1::Int64,
                  node2::Int64)
  return _path_between(tree, node1, node2, true)
end


"""
branchpath(tree::Tree,
           node::Int64)

Branch pathway through which a specified node connects to a root
"""
function branchpath(tree::Tree,
                    node::Int64)
  path = Int64[]
  _to_root(tree, node, path, false)
  return path
end


"""
branchpath(tree::Tree,
           node1::Int64,
           node2::Int64)

Branch pathway through which two specified nodes connect
"""
function branchpath(tree::Tree,
                    node1::Int64,
                    node2::Int64)
  return _path_between(tree, node1, node2, false)
end
