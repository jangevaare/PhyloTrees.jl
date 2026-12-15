using PhyloTrees
using Test

g = Tree()
addnode!(g)
branch!(g, 1, 10.0)
branch!(g, 1, 5.0)
branch!(g, 2, 20.0)

@test length(findroots(g)) == 1
@test length(findleaves(g)) - 1 == length(findinternals(g))

for i = 1:length(g.nodes)
  @test length(g.nodes[i].out) <= 2
  @test length(g.nodes[i].in) <= 1
end

@test areconnected(g, 1, 2)
@test nodepath(g, 1, 2) == [1, 2]
@test branchpath(g, 1, 2) == [1]
@test distance(g, 1, 2) == 10.0
@test distance(g, 1, 4) == 30.0
@test distance(g, 4, 3) == 35.0

@test sum(distance(g)) > 0.

@test_nowarn PhyloTrees._treeplot(g)

@testset "Tree edits maintain both ends of each branch" begin
  t = Tree()
  addnodes!(t, 6)
  addbranch!(t, 1, 2, 1.0)
  addbranch!(t, 2, 3, 2.0)
  addbranch!(t, 1, 4, 3.0)
  addbranch!(t, 4, 5, 4.0)
  snapshot = DistanceIndex(t)
  edges = copy(t.branches)
  links(tree) = Dict(i => (copy(n.in), copy(n.out)) for (i, n) in tree.nodes)
  before = links(t)
  @test_throws ErrorException branch!(t, 1, -1.0)
  @test_throws ErrorException setlength!(t, 2, -1.0)
  @test_throws ErrorException settarget!(t, 2, 2)
  @test_throws ErrorException settarget!(t, 2, 5)
  @test_throws ErrorException setsource!(t, 2, 3)
  @test_throws ArgumentError settarget!(t, 2, 1)
  @test_throws ArgumentError setsource!(t, 1, 3)
  @test setsource!(t, 1, 1) === t
  @test settarget!(t, 1, 2) === t
  @test links(t) == before
  @test t.branches == edges

  @test setheight!(t, 2.5) === t
  @test t.height == 2.5
  @test setlength!(t, 2, 4.5) === t
  @test edges[2].length == 2.0
  @test t.branches[2].length == 4.5
  @test distance(t, 3) == 5.5
  @test settarget!(t, 2, 6) === t
  @test isempty(t.nodes[3].in)
  @test childnodes(t, 2) == [6]
  @test setsource!(t, 2, 4) === t
  @test isempty(t.nodes[2].out)
  @test childnodes(t, 4) == [5, 6]
  @test parentnode(t, 6) == 4
  @test distance(t, 6) == 7.5
  @test distance(snapshot, 3) == 3.0
  @test changeheight!(t, 1.0) === t
  @test changetarget!(t, 2, 3) === t
  @test changesource!(t, 2, 2) === t
  @test changelength!(t, 2, 2.0) === t
  @test t.branches == edges
  @test links(t) == before
  @test deletebranch!(t, 2) === t
  @test isempty(t.nodes[2].out) && isempty(t.nodes[3].in)
end

@testset "Tree queries and paths" begin
  @test_logs begin
    @test isempty(findroots(Tree()))
    @test isempty(findleaves(Tree()))
    @test isempty(findinternals(branch!(addnode!(Tree()), 1, 1.0)))
    @test isempty(distance(Tree()))
  end
  @test descendantnodes(g, 1) == [2, 3, 4]
  @test leafnodes(g, 1) == [3, 4]
  @test leafcount(g, 3) == 0
  @test nodepath(g, 4) == [4, 2, 1]
  @test branchpath(g, 4) == [3, 1]
  @test ancestornodes(g, 4) == [2, 1]
  @test ancestorcount(g, 4) == 2
  @test nodepath(g, 4, 3) == [4, 2, 1, 3]
  @test branchpath(g, 3, 4) == [2, 1, 3]
  @test branchpath(g, 2, 4) == [3]
  @test nodepath(g, 2, 2) == [2]
  @test isempty(branchpath(g, 4, 4))
  @test_throws ErrorException nodepath(g, 0)
  @test_throws ErrorException branchpath(g, 7)
end

@testset "Tree plot coordinates" begin
  t = deepcopy(g)
  setheight!(t, 2.0)
  xs, ys, leaves, nodes = PhyloTrees._treeplot(t)
  @test nodes == [2, 3, 4]
  @test leaves == [2, 3]
  @test xs == [[12, 2, 2], [7, 2, 2], [32, 12, 12]]
  @test ys == [[0.25, 0.25, 0.5], [0.75, 0.75, 0.5], [0.25, 0.25, 0.25]]
  @test all(isempty, PhyloTrees._treeplot(Tree()))
  setlength!(t, 3, Inf)
  @test_throws ErrorException PhyloTrees._treeplot(t)
end

@testset "Postorder traversal" begin
  @test isempty(postorder(Tree()))
  forest = Tree()
  for id in (10, 20, 30, 40, 50, 60)
    forest.nodes[id] = PhyloTrees.Node()
  end
  addbranch!(forest, 10, 20, 1.0)
  addbranch!(forest, 10, 30, 1.0)
  addbranch!(forest, 40, 50, 1.0)
  @test sort(findnonleaves(forest)) == [10, 40, 60]
  @test_throws ErrorException branchpath(forest, 10, 40)
  @test_throws ErrorException nodepath(forest, 30, 60)
  xs, ys, leaves, nodes = PhyloTrees._treeplot(forest)
  @test sort(nodes) == [20, 30, 50]
  @test leaves == [1, 2, 3]
  @test sort(first.(ys)) ≈ [1/6, 1/2, 5/6]
  order = postorder(forest)
  @test Set(order) == Set(keys(forest.nodes))
  @test length(order) == length(forest.nodes)
  positions = Dict(node => i for (i, node) in enumerate(order))
  @test all(positions[b.target] < positions[b.source] for b in values(forest.branches))
  # Deep trees must not depend on the language call stack.
  chain = Tree()
  for id in 1:10000
    chain.nodes[id] = PhyloTrees.Node()
    if id > 1
      chain.branches[id-1] = PhyloTrees.Branch(id-1, id, 1.0)
      push!(chain.nodes[id-1].out, id-1)
      push!(chain.nodes[id].in, id-1)
    end
  end
  @test postorder(chain) == collect(10000:-1:1)
  @test ancestorcount(chain, 10000) == 9999
  @test descendantcount(chain, 1) == 9999
  addbranch!(forest, 20, 10, 1.0)
  @test_throws ArgumentError postorder(forest)
  @test_throws ArgumentError descendantnodes(forest, 10)
  @test_throws ArgumentError nodepath(forest, 20)
  @test_throws ArgumentError branchpath(forest, 20)
  cycle = addnodes!(Tree(), 2)
  addbranch!(cycle, 1, 2, 1.0)
  addbranch!(cycle, 2, 1, 1.0)
  @test_logs (:warn, "No leaves detected") findleaves(cycle)
end


@testset "Indexed distances" begin
  index = DistanceIndex(g)
  for a in keys(g.nodes), b in keys(g.nodes)
    @test distance(index, a, b) ≈ distance(g, a, b)
  end
  for a in keys(g.nodes)
    @test distance(index, a) ≈ distance(g, a)
  end
  leaves = findleaves(g)
  @test distance(g) ≈ [distance(g, a, b) for a in leaves, b in leaves]
  @test size(distance(Tree())) == (0, 0)
  t = Tree()
  for id in (10, 20, 30, 40, 99)
    t.nodes[id] = PhyloTrees.Node()
  end
  addbranch!(t, 10, 20, 1e16)
  addbranch!(t, 20, 30, 1.0)
  addbranch!(t, 20, 40, 2.0)
  snapshot = DistanceIndex(t)
  @test distance(snapshot, 30, 40) == 3.0
  @test distance(snapshot, 99) == 0.0
  @test_throws ErrorException distance(snapshot, 30, 99)
  @test_throws KeyError distance(snapshot, 30, 100)
  t.branches[3] = PhyloTrees.Branch(20, 40, 5.0)
  @test distance(snapshot, 30, 40) == 3.0
  @test distance(DistanceIndex(t), 30, 40) == 6.0
  # Exercise multiple lifting levels, ancestor queries, and a zero-length edge.
  chain = Tree()
  addnodes!(chain, 65)
  for i in 2:65
    addbranch!(chain, i-1, i, i == 2 ? 0.0 : i/10)
  end
  snapshot = DistanceIndex(chain)
  for a in (1, 2, 17, 32, 65), b in (1, 3, 18, 33, 64)
    @test distance(snapshot, a, b) ≈ distance(chain, a, b)
  end
end
