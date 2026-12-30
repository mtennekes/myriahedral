\donttest{
net = mh_net_world()
plot(net)

# portrait, with space for the legend in the top left corner
plot(mh_net_world(legend = "topleft", page = "portrait"))

# rotated for a map without the ocean
net_land = mh_net_world(land_only = TRUE)
plot(mh_unfold(mh_land, net_land))

# another layout
plot(mh_net_world("africa"))
}
