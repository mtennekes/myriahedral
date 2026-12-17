\donttest{
net = mh_net()
# which countries are split by the cuts?
if (requireNamespace("tmap", quietly = TRUE)) {
	data(World, package = "tmap")
	cuts = mh_cuts(World, net)
	World$name[cuts$split]
}

plot(mh_land, col = "#F5EAC8", border = NA)
plot(mh_cut_lines(net), col = "#C0392B", add = TRUE)
}
