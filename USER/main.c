#include "stm32f10x.h"


void delay( unsigned int count)
{
	unsigned int i ;
	
	for( ; count > 0 ;count--)
	{
		 for( i =   0 ; i < 5000 ; i ++)
		 ;
	}
}

int main(void)
{
	int i = 0;
	unsigned short led_buf[12] = {0xff,0xfe,0xfc,0xf8,0xf1,0xe3,0xc7,0x8f,0x1f,0x3f,0x7f};
	unsigned short kk=0;
	GPIO_InitTypeDef GPIO_str ;	
	
	RCC_APB2PeriphClockCmd(RCC_APB2Periph_GPIOB , ENABLE);
	
	GPIO_str.GPIO_Pin = GPIO_Pin_0 | GPIO_Pin_1 | GPIO_Pin_2| GPIO_Pin_3| GPIO_Pin_4| GPIO_Pin_5| GPIO_Pin_6| GPIO_Pin_7;
	GPIO_str.GPIO_Speed = GPIO_Speed_50MHz ;
	GPIO_str.GPIO_Mode = GPIO_Mode_Out_PP ;
	
	GPIO_Init(GPIOB , &GPIO_str); //已设置 PB口 0--7脚 为输出模式 
	
	
	// 0xff,0xfe,0xfc,0xf8,0xf1,0xe3,0xc7,0x8f,0x1f,0x3f,0x7f
	while(1) 
	{
		 for( i = 0 ; i < 12 ; i++)
		{
			  kk = ~((0x07 << i) >> 4);
			  GPIO_Write(GPIOB,kk );
			  //GPIO_Write(GPIOB,led_buf[i] );
			  delay(150);
		 }
		 /* i = 0;
      GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
		  GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
		  GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
		  GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
		  GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
		  GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
		  GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
			 GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
			GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
			GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
			GPIO_Write(GPIOB,led_buf[i] );
		  i++;
		  delay(500);
		*/
		  
	}
}
