Accelerated WEKA was designed to provide an easy installation process.

## Linux

Accelerated WEKA simplifies the installation process by using the [conda environment](https://docs.conda.io/en/latest/). This makes straightforward to use Accelerated WEKA from the beginning. Once you have conda installed, Accelerated WEKA can be installed by issuing the following command:

```sh
conda create --solver=libmamba -n accelweka -c rapidsai -c conda-forge -c nvidia -c waikato weka
```

Conda will take care of the configuration of dependencies, and after finishing the installation, you can start using Accelerated WEKA immediately by activating the newly created environment.
```sh
conda activate accelweka
```

And finally, launching WEKA GUI
```sh
weka
```

Alternatively, you can run stuff from the command line:

```sh
weka -main weka.Run .RandomRBF -n 100000 -a 500 > RBFa500n100k.arff
weka -memory 48g -main weka.Run weka.classifiers.rapids.CuMLRandomForestClassifier -split-percentage 80 -t $(pwd)/RBFa500n100k.arff
```

Or Programatically through Java.

## Windows

RAPIDS does not run directly on Windows, so the Windows installer sets up Accelerated WEKA in its own Linux environment, using the Windows Subsystem for Linux (WSL 2). You do not need to use Linux yourself.

You need:

- Windows 11 on a 64-bit Intel or AMD processor, with virtualization turned on in the BIOS/UEFI settings
- an NVIDIA GPU with compute capability 7.0 or higher, and a current [NVIDIA driver](https://www.nvidia.com/drivers)
- 25 GB of free disk space

To install:

1. Download `acceleratedWEKA-Setup.exe` from the [releases page](https://github.com/Waikato/acceleratedWEKA/releases) and run it. It downloads several GB. If Windows shows a "Windows protected your PC" message, that is because the installer is not signed: select **More info**, then **Run anyway**.
2. If WSL is not turned on yet, the installer asks for administrator rights and then for a restart. It opens again after you sign in.
3. Open **acceleratedWEKA** from the Start menu. Your Windows drives are under `/mnt`, for example `/mnt/c/Users`.

To run WEKA from the command line, open **acceleratedWEKA command prompt** from the Start menu. Windows paths work:

```bat
weka -main weka.Run .RandomRBF -n 10000 -a 50 -o C:\data\RBFa50n10k.arff
weka -memory 12g -main weka.Run weka.classifiers.rapids.CuMLSVC -split-percentage 80 -t C:\data\RBFa50n10k.arff
```

Only one GPU can be used on Windows, so the `-dask` options for several GPUs do not apply.

To remove Accelerated WEKA, uninstall it from Windows Settings. This deletes its Linux environment and any files saved inside it, but not files in your Windows folders. WSL itself stays installed.

## Help

Feel welcome to [open an issue on GitHub](https://github.com/Waikato/acceleratedWEKA/issues/new) if you are having any trouble.
