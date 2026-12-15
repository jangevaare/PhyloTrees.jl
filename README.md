# PhyloTrees.jl
[![DOI](https://zenodo.org/badge/52979997.svg)](https://zenodo.org/badge/latestdoi/52979997)
[![Latest Release](https://img.shields.io/github/release/jangevaare/PhyloTrees.jl.svg)](https://github.com/jangevaare/PhyloTrees.jl/releases/latest)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](https://github.com/jangevaare/PhyloTrees.jl/blob/master/LICENSE)

[![test-lts](https://github.com/jangevaare/PhyloTrees.jl/actions/workflows/test-lts.yml/badge.svg)](https://github.com/jangevaare/PhyloTrees.jl/actions/workflows/test-lts.yml)
[![test-stable](https://github.com/jangevaare/PhyloTrees.jl/actions/workflows/test-stable.yml/badge.svg)](https://github.com/jangevaare/PhyloTrees.jl/actions/workflows/test-stable.yml)
[![test-nightly](https://github.com/jangevaare/PhyloTrees.jl/actions/workflows/test-nightly.yml/badge.svg)](https://github.com/jangevaare/PhyloTrees.jl/actions/workflows/test-nightly.yml)
[![codecov.io](http://codecov.io/github/jangevaare/PhyloTrees.jl/coverage.svg?branch=master)](http://codecov.io/github/jangevaare/PhyloTrees.jl?branch=master)

## Introduction

The objective of `PhyloTrees.jl` is to provide fast and simple tools for working with rooted phylogenetic trees in [Julia](http://julialang.org).

## Installation

The current release can be installed from the Julia REPL with:

```julia
pkg> add PhyloTrees
```

The development version (master branch) can be installed with:

```julia
pkg> add PhyloTrees#master
```

## Usage

There are several ways to add nodes and branches to our `Tree`, see below for examples

    > # Initialize the tree
    > exampletree = Tree()

    Phylogenetic tree with 0 nodes and 0 branches

    > # Add a node to the tree
    > addnode!(exampletree)

    Phylogenetic tree with 1 nodes and 0 branches

Branches have `Float64` lengths

    > # Add a node, connect it to node 1 with a branch 5.0 units in length
    > branch!(exampletree, 1, 5.0)

    Phylogenetic tree with 2 nodes and 1 branches

    > # Add 2 nodes
    > addnodes!(exampletree, 2)

    Phylogenetic tree with 4 nodes and 1 branches

    > # Add a branch from node 2 to node 3 10.0 units in length
    > addbranch!(exampletree, 2, 3, 10.0)

    Phylogenetic tree with 4 nodes and 2 branches

We can quickly look at the nodes present in our `Tree`:

    > collect(exampletree.nodes)

    [unattached node]
    [branch 1]-->[internal node]-->[branch 2]
    [branch 2]-->[leaf node]
    [root node]-->[branch 1]

### Other capabilities

Use `distance(tree, a, b)` to measure the path between two nodes. For many
queries, create `index = DistanceIndex(tree)` once and then call
`distance(index, a, b)`. The index is a snapshot. Rebuild it after changing
branch lengths or connections. Use `postorder(tree)` for an ordering in which
each node follows its children.

Use `setheight!(tree, height)` to set the tree's height and
`setlength!(tree, branch, length)` to change a branch length. To reconnect
an existing branch, use `setsource!(tree, branch, source)` or
`settarget!(tree, branch, target)`. Both update the connected nodes and
reject changes that would create a cycle or give a node two parents.

A [plot recipe](https://github.com/JuliaPlots/RecipesBase.jl) is provided for `Tree`s. The following `Tree` has been generated and plotted using code in [READMETREE.jl](READMETREE.jl).

![Tree Plot](treeplot.png)

There are many other functions available that are helpful when dealing with trees including:
`changesource!`,
`changetarget!`,
`indegree`,
`outdegree`,
`isroot`,
`isleaf`,
`isinternal`,
`findroots`,
`findleaves`,
`findinternals`,
`findnonroots`,
`findnonleaves`,
`findexternals`,
`areconnected`,
`nodepath`,
`branchpath`,
`parentnode`,
`childnodes`,
`descendantnodes`,
`descendantcount`,
`leafnodes`,
`leafcount`,
`ancestorcount`,
`ancestornodes`, and
`nodetype`. These work nicely with [Julia's elegant function vectorization](https://docs.julialang.org/en/v1/manual/functions/#man-vectorized-1). An example of this in action can be seen in the in our [plot recipe code](src/plotrecipe.jl).
