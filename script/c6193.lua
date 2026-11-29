-- WXEX2-80 似之遊　ハイ＆ロー
-- 【自】：このシグニがあなたの効果によって場からトラッシュに置かれたとき、各プレイヤーは手札からカードを１枚公開する。その後、あなたのトラッシュからこの方法で公開されたシグニ２枚のレベルの差以下のレベルを持つ《似之遊　ハイ＆ロー》以外の黒の＜遊具＞のシグニ１枚を対象とし、それを場に出す。（公開されたシグニが１枚の場合、そのシグニ以下のレベルを持つシグニを場に出す。シグニが０枚の場合、何もしない）
local s,id=GetID()
function s.initial_effect(c)
  -- 패가 있으면 반드시 공개(FAQ 1). 시그니가 1장이면 그 레벨 이하, 0장이면 아무 일 없다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return e:GetHandler():IsPreviousLocation(LOCATION_SZONE) and rp==tp and r&(REASON_EFFECT+REASON_COST)~=0
  end)
  e1:SetOperation(function(e,tp)
    local lv={}
    for _,p in ipairs{tp,1-tp} do
      local x=Duel.SelectCards(p,Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil),1,1):GetFirst()
      if x then
        Duel.RevealCards(x)
        if x:IsSigni() then lv[#lv+1]=x:GetLevel() end
      end
    end
    if #lv==0 then return end
    local lim=#lv==2 and math.abs(lv[1]-lv[2]) or lv[1]
    local tc=Duel.SelectTarget(tp,function(x)
      return aux.ClassFilter(0,RACE_YUGU)(x) and x:IsColor(COLOR_BLACK) and x:GetLevel()<=lim and not x:IsCardName(id)
    end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if tc then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
end
