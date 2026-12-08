clear all
import delimited "C:\Users\sdhungan\Desktop\nike_data_cleaned.csv", clear

generate myDate = date(date, "MDY")
format myDate %td
tsset myDate, daily

* making data to n number of observation
generate myDate2 = _n
tsset myDate2

generate dif1_close = D.close

label variable close "Nike Close Price (USD)"
label variable dif1_close "Daily Change in Nike Close Price (USD)"

* descriptive 

summarize close
tsline close, title("Nike Close Price 2015-2026") ytitle("Price (USD)") xtitle("Trading Day")

* stationarity check of white noise

ac  close, lags(40)
pac close, lags(40)
dfuller close, noconstant regress lags(0)
dfuller close, drift      regress lags(0)
dfuller close, trend      regress lags(0)
* not rejecting H0 - close is I(1)

* differencing

tsline dif1_close, title("First Difference of Close") yline(0)
ac  dif1_close, lags(40)
pac dif1_close, lags(40)
dfuller dif1_close, noconstant regress lags(0)
dfuller dif1_close, drift      regress lags(0)
dfuller dif1_close, trend      regress lags(0)
* the results shows non-staionary

* arima test 

quietly arima close, arima(1,1,0)
estimates store arima_110
quietly arima close, arima(1,1,1)
estimates store arima_111
quietly arima close, arima(2,1,2)
estimates store arima_212
estimates stats arima_110 arima_111 arima_212

* going with 2,1,2 (best aic)
arima close, arima(2,1,2)
capture drop arima_resid
capture drop arima_resid_sq
predict arima_resid, residuals
generate arima_resid_sq = arima_resid^2
summarize arima_resid_sq

ac arima_resid, lags(40)
pac arima_resid, lags(40)
wntestq arima_resid, lags(40)

*state space models

* same two models as tutorial 6 task 2
* obs eq:   dif1_close_t = economy_t        (coeff = 1)
* state eq: economy_t = rho*economy_{t-1} + e

constraint 1 [dif1_close]economy = 1

* model A - no observation noise
sspace (economy L.economy, state) (dif1_close economy, noerror noconstant), constraints(1) nolog
estimates store ssm_A
estat ic

* model B - observation noise, no constant in state
sspace (economy L.economy, state noconstant) (dif1_close economy),constraints(1) nolog
estimates store ssm_B
estat ic

estimates stats arima_212 ssm_A ssm_B

* residuals white noise test  for ssm

sspace (economy L.economy, state noconstant) (dif1_close economy), constraints(1)

capture drop ssm_resid
predict ssm_resid, residuals equation(dif1_close)

tsline ssm_resid, title("SSM Residuals") yline(0)
ac  ssm_resid, lags(40)
pac ssm_resid, lags(40)
wntestq ssm_resid, lags(40)

*bayesian check

bayes: regress dif1_close L.dif1_close
bayes, normalprior(1): regress dif1_close L.dif1_close
bayes, prior({dif1_close:L.dif1_close}, uniform(-1,1)): regress dif1_close L.dif1_close