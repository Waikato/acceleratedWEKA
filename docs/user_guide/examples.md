# Examples

All examples run from a terminal with the `accelweka` conda environment active.
Paths passed with `-t` should be absolute, because the `weka` launcher runs from its own install folder.

## Classification on one GPU

```sh
weka -main weka.Run .RandomRBF -n 10000 -a 50 > RBFa50n10k.arff
weka -memory 12g -main weka.Run weka.classifiers.rapids.CuMLRandomForestClassifier \
  -split-percentage 80 -t $(pwd)/RBFa50n10k.arff
```

Swap `CuMLRandomForestClassifier` for any classifier listed in [Features](features.md), for example `CuMLSVC`, `CuMLLogisticRegression` or `CuMLKNeighborsClassifier`.

Settings have the same names as in [cuML](https://docs.rapids.ai/api/cuml/stable/), for example `-n_estimators 200 -max_depth 12` for a random forest.

## Regression on one GPU

```sh
weka -main weka.Run .MexicanHat -n 1000 -N 0.1 > MHReg.arff
weka -memory 12g -main weka.Run weka.classifiers.rapids.CuMLRandomForestRegressor \
  -split-percentage 80 -t $(pwd)/MHReg.arff
```

## Using several GPUs

Add `-dask` to train on several GPUs through Dask:

```sh
weka -memory 12g -main weka.Run weka.classifiers.rapids.CuMLKNeighborsClassifier \
  -dask -split-percentage 80 -t $(pwd)/RBFa50n10k.arff
```

See [Features](features.md) for the algorithms that support multi-GPU mode.
