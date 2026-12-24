Accelerated WEKA provides support to all algorithms from the previous packages.
In addition, wekaRAPIDS provides integration with the RAPIDS library, which offers both Single and Multi-GPU support.
Below, you can find the RAPIDS algorithms currently supported by wekaRAPIDS.  

Each one is a classifier of its own under `weka.classifiers.rapids`, named `CuML` plus its name in cuML.

### Single GPU support

The algorithms currently supported by Accelerated WEKA are:

- CuMLLinearRegression
- CuMLLogisticRegression
- CuMLRidge
- CuMLLasso
- CuMLElasticNet
- CuMLLars
- CuMLKernelRidge
- CuMLMBSGDClassifier
- CuMLMBSGDRegressor
- CuMLMultinomialNB
- CuMLComplementNB
- CuMLBernoulliNB
- CuMLGaussianNB
- CuMLRandomForestClassifier
- CuMLRandomForestRegressor
- CuMLSVC
- CuMLSVR
- CuMLLinearSVC
- CuMLLinearSVR
- CuMLKNeighborsRegressor
- CuMLKNeighborsClassifier

### Multi-GPU support

These algorithms can use several GPUs when you add `-dask`, or turn on *use Dask* in the GUI:

- CuMLKNeighborsRegressor
- CuMLKNeighborsClassifier
- CuMLLinearRegression
- CuMLLogisticRegression
- CuMLRidge
- CuMLLasso
- CuMLElasticNet
- CuMLMultinomialNB
- CuMLRandomForestClassifier
- CuMLRandomForestRegressor

### Commands from older versions

wekaRAPIDS 0.2 removed `CuMLClassifier` and `CuMLDaskClassifier`, together with `-learner`, `-parameters` and `-py-command`.
The [wekaRAPIDS README](https://github.com/Waikato/wekaRAPIDS#changes-from-version-01) shows how to translate old commands.
