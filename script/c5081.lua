-- WXDi-P03-038 紅天姫　ゼウシアス
-- 【ライズ】あなたの＜天使＞のシグニ１体の上に置く
-- 【自】：このシグニがアタックしたとき、このシグニの下に白の＜天使＞がある場合、次の対戦相手のターン終了時まで、このシグニのパワーは＋3000されこのシグニは【シャドウ（シグニ）】を得る。青の＜天使＞がある場合、カードを２枚引く。緑の＜天使＞がある場合、【エナチャージ２】をする。
-- 【出】《無》：あなたのトラッシュから＜天使＞のシグニ１枚を対象とし、それをこのシグニの下に置く。
local s,id=GetID()
function s.initial_effect(c)
  aux.AddRise(c,aux.ClassFilter(0,RACE_TENSHI),1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local col=0
    for x in h:GetUnderGroup():Iter() do
      if x:IsClass(0,RACE_TENSHI) then col=col|x:GetColor() end
    end
    if col&COLOR_WHITE~=0 and h:IsLocation(LOCATION_SZONE) then
      aux.AddPower(e,h,3000):SetReset(RESET_PHASE+PHASE_END,2)  -- [まで] 次の対戦相手のターン終了時まで
      -- 시그니의 라이프 버스트도 막는다(FAQ 2)
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_SHADOW)
      e1:SetValue(function(e2,x) return x:IsSigni() end)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      h:GrantEffect(e1)
    end
    if col&COLOR_BLUE~=0 then Duel.Draw(tp,2) end
    if col&COLOR_GREEN~=0 then Duel.EnaCharge(tp,2) end
  end)
  c:RegisterEffect(e1)
  -- 코스트로 낸 ＜天使＞도 고를 수 있다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,tc) end
  end)
  c:RegisterEffect(e2)
end
