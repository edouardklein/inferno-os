#define PWM1_BASE 0x73fb4000
#define PWM2_BASE 0x73fb8000

/* PWM control, sample and period registers - see MCIMX51, chapter 47. */
#define PWM0_CR PWM1_BASE
#define PWM0_SAR (PWM1_BASE + 0x0c)
#define PWM0_PR (PWM1_BASE + 0x10)

#define PWM0_CLK32  0x30000
#define PWM0_EN     0x00001

void pwm_set_value(unsigned int value);
