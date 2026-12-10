### **Query raster asynchronously:**

**BACKGROUND**

Fraction of Absorbed Photosynthetically Active Radiation (FAPAR) is a biophysical measurement corresponding to the percentage of sunlight that is absorbed green vegetation. The data is measured by the <a href="https://en.wikipedia.org/wiki/Moderate_Resolution_Imaging_Spectroradiometer" target="_blank">MODIS sensors</a> on NASA’s <a href="https://en.wikipedia.org/wiki/Terra_(satellite)" target="_blank">Terra</a> and <a href="https://en.wikipedia.org/wiki/Aqua_(satellite)" target="_blank">Aqua</a> satellites. The image resolution is 500m and is a composite of data collected by both satellites over an 8 day period.

**IMPLEMENTATION**

Draw a polygon on the map over land, select a date and click *Load imagery* and the data will become visible on the map. You can chose a random location to draw the polygon by clicking the *Pick a random location* button. The maximum permitted size of the polygon is approximately 200 km by 200 km and selecting a larger polygon will return an error.

Data are obtained from the Oak Ridge National Laboratory (ORNL) Distributed Active Archive Center (DAAC) MODIS web service, which does not require an account. The service returns the values of the `Fpar_500m` layer for a distance either side of a central point e.g. https://modis.ornl.gov/rst/api/v1/MCD15A2H/subset?latitude=52.25&longitude=0.75&startDate=A2023169&endDate=A2023169&kmAboveBelow=28&kmLeftRight=18&band=Fpar_500m and these are converted to a raster, reprojected and cropped to the selected area by `{terra}` functions. The service limits requests to 100 km either side of the central point.

Areas that are permanent water, urban areas are returned as missing values and other reasons also result in missing values. Information on the missing values present in the selected area are logged in the logger.

Due to the download occurring asynchronously, the logger is not available from inside the function so messages are returned and sent to the logger inside the module server function. Additionally, for the raster to be passed between processes, it is <a href="https://rdrr.io/cran/terra/man/wrap.html" target="_blank">wrapped</a> inside the function and unwrapped inside the server function. 

**REFERENCES**

* <a href="https://lpdaac.usgs.gov/products/mcd15a2hv061/" target="_blank">MCD15A2H product guide</a>
* <a href="https://modis.ornl.gov/data/modis_webservice.html" target="_blank">ORNL DAAC MODIS web service documentation</a>
