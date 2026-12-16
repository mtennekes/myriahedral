net = mh_net(mh_mesh("cube", level = 0), center = c(0, 0))
oldpar = par(mfrow = c(1, 3))
for (t in c(0, 0.5, 1)) mh_plot_fold(net, t = t)
par(oldpar)
