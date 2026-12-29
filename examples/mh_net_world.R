\donttest{
net = mh_net_world()
plot(net)

# portrait, with space for the legend in the top left corner
plot(mh_net_world(legend = "topleft", page = "portrait"))

# another layout
plot(mh_net_world("africa"))
}
